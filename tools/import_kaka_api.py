import html
from pathlib import Path
import re
import sys

ROOT = Path(__file__).resolve().parents[1]
SCALARS = {"string": "String", "integer": "Int", "long": "Int64", "boolean": "Bool",
           "bigdecimal": "Decimal", "list<string>": "[String]", "list<long>": "[Int64]",
           "list<integer>": "[Int]"}
STRINGS = {"language", "otherAppNames", "keyboards", "yxAccIds"}
OBJECTS = {"items": "GiftItem",
           "userLocationAddressVO": "Location"}


def clean(value):
    return html.unescape(re.sub(r'<[^>]+>', '', value)).strip()


def parameters(section):
    fields = []
    for row in re.findall(r'<tr>(.*?)</tr>', section, re.S):
        cells = [clean(c) for c in re.findall(r'<td[^>]*>(.*?)</td>', row, re.S)]
        if not cells:
            continue
        name, _, path, kind, required, _, _, _ = cells
        if not re.fullmatch('[A-Za-z][A-Za-z0-9]*', name):
            raise ValueError(name)
        fields.append((name, path.removeprefix('$.'), kind, required == '必填'))
    return fields


def read(source):
    seen = set()
    for article in re.findall(r'<article [^>]*>(.*?)</article>', source, re.S):
        method = re.search(r'<span class="method (post|get)">', article)[1].upper()
        path = re.search(r'<code class="path">(/_v2/[-a-zA-Z0-9/]+)</code>', article)[1]
        words = re.split('[-/]', path[5:])
        name = words[0] + ''.join(w[:1].upper() + w[1:] for w in words[1:])
        if name in seen:
            raise ValueError(name)
        seen.add(name)
        title = clean(re.search(r'<h2 class="tpl-name">(.*?)<span', article, re.S)[1])
        tables = dict(re.findall(r'<h3>([^<]+)</h3>.*?<table[^>]*>(.*?)</table>', article, re.S))
        query = 'Query Params' in tables
        if query != (method == 'GET') or ('Request Body' in tables and query):
            raise ValueError(path)
        fields = parameters(tables.get('Query Params' if query else 'Request Body', ''))
        yield name, path, method, title, fields, parameters(tables.get("Response", ""))
    if not seen or len(seen) != source.count('<article '):
        raise ValueError("Unrecognized document layout")


def production(source):
    if '尚未发布别名' not in source:
        raise ValueError("Use the original-name opiV2 snapshot, not the published wire document")

    def fields(table):
        result = []
        for row in re.findall(r'<tr>(.*?)</tr>', table, re.S):
            cells = [clean(c) for c in re.findall(r'<td[^>]*>(.*?)</td>', row, re.S)]
            if not cells:
                continue
            label, path, kind, required, _, _ = cells
            path = path.removeprefix('$.')
            key = path.rsplit('.', 1)[-1].split('[')[0]
            if not re.fullmatch('[A-Za-z][A-Za-z0-9]*', key) or not label.startswith(key) or required not in ('是', '否'):
                raise ValueError("Unrecognized opiV2 field")
            result.append((key, path, kind, required == '是'))
        return result

    operations = {}
    for article in re.findall(r'<article [^>]*>(.*?)</article>', source, re.S):
        method = re.search(r'<span class="opi-method">(POST|GET)</span>', article)[1]
        path = re.search(r'<code class="opi-path">(/_v2/[-a-zA-Z0-9/]+)</code>', article)[1]
        tables = dict(re.findall(r'<h3 class="opi-subtitle">([^<]+)</h3>.*?<table[^>]*>(.*?)</table>', article, re.S))
        if path in operations or (method == 'GET') != ('Query 参数' in tables) or '请求头' not in tables:
            raise ValueError(path)
        arguments = fields(tables.get('Query 参数' if method == 'GET' else '请求体', ''))
        operations[path] = (method, arguments, fields(tables.get('响应 result', '')))
    if not operations or len(operations) != source.count('<article '):
        raise ValueError("Incomplete opiV2 document")
    return operations


def swift_type(name, kind):
    if kind == 'array' or name == 'excludeAnchorIds':
        return '[String]' if name in STRINGS else '[Int64]'
    if name in OBJECTS:
        return OBJECTS[name] if kind == 'object' else '[' + OBJECTS[name] + ']'
    return SCALARS[kind.lower()]


def generate(operations):
    lines = ['import Foundation', '', 'enum KakaV2Path: String, Sendable {']
    for name, path, *_ in operations:
        lines.extend([f'    case {name} = "{path}"'])
    lines += ['', '    var method: String {']
    for name, path, method, *_ in operations:
        if method == 'GET':
            lines.extend([f'        if self == .{name} {{ return "GET" }}'])
    lines += ['        return "POST"', '    }'] + validation(operations)
    lines += ['}', '', 'struct KakaV2Request: Sendable {',
              '    let path: KakaV2Path', '    let body: Data', '',
              '    private init(_ path: KakaV2Path, _ fields: [String: Any?]) throws {',
              '        self.path = path',
              '        body = try KakaRemoteClient.json(fields.compactMapValues { $0 })',
              '    }']
    for name, path, _, _, fields, _ in operations:
        params, args, block = [], [], ['']
        for key, field, kind, required in fields:
            if '.' in field:
                continue
            swift = swift_type(key, kind)
            params.append(f'{key}: {swift}' + ('' if required else '? = nil'))
            value = key
            if key in OBJECTS:
                nested = [f for f in fields if f[1].startswith(key + '.')]
                if not nested:
                    raise ValueError(field)
                block.append('    struct ' + OBJECTS[key] + ': Sendable {')
                for child, _, childkind, needed in nested:
                    block.append(f'        var {child}: {swift_type(child, childkind)}' + ('' if needed else '? = nil'))
                pairs = ', '.join(f'"{k}": {k}' for k, *_ in nested)
                block.extend(['        fileprivate var json: [String: Any] {',
                              '            let fields: [String: Any?] = [' + pairs + ']',
                              '            return fields.compactMapValues { $0 }', '        }', '    }', ''])
                value += ('' if required else '?') + ('.json' if kind == 'object' else '.map { $0.json }')
            args.append(f'"{key}": {value}')
        sep = ',\n        ' if len(params) > 3 else ', '
        args_sep = ',\n            ' if len(args) > 3 else ', '
        block.append(f'    static func {name}(' + sep.join(params) + ') throws -> Self {')
        block.append(f'        try Self(.{name}, [' + (args_sep.join(args) or ':') + '])')
        block.append('    }')
        lines.extend(block)
    return '\n'.join(lines + ['}', ''])


def validation(operations):
    groups = {}
    for name, path, _, _, fields, _ in operations:
        allowed = tuple(k for k, f, *_ in fields if '.' not in f)
        required = tuple(k for k, f, _, req in fields if req and '.' not in f)
        groups.setdefault((allowed, required), []).append(name)
    result = ['', '    func accepts(_ fields: [String: Any]) -> Bool {',
              '        let keys = Set(fields.keys)', '        switch self {']
    for (allowed, required), names in groups.items():
        def strings(names):
            return '[' + ', '.join(f'"{n}"' for n in names) + ']'
        block = ['        case ' + ',\n             '.join('.' + n for n in names) + ':']
        if not allowed:
            block.append('            return keys.isEmpty')
        else:
            expression = 'keys.isSubset(of: ' + strings(allowed) + ')'
            if required:
                expression += ' && ' + strings(required) + '.allSatisfy { fields[$0] != nil && !(fields[$0] is NSNull) }'
            block.append('            return ' + expression)
        result.extend(block)
    return result + ['        }', '    }']


def reply_fields(fields, indent):
    children = {}
    for key, path, kind, _ in fields:
        name, _, suffix = path.replace('[]', '').replace('[*]', '').partition('.')
        if 'call' in name.lower() or name == 'videoPrice':
            continue
        kind_here, sub = children.setdefault(name, ('Object', []))
        if suffix:
            sub.append((key, suffix, kind, False))
        else:
            children[name] = (kind, sub)
    lines = []
    for key, (kind, sub) in children.items():
        if not re.fullmatch('[a-zA-Z_][a-zA-Z0-9_]*', key):
            raise ValueError(key)
        name = 'isSelf' if key == 'self' else key
        if name == 'raw':
            raise ValueError(name)
        kind = kind.lower()
        field = f'field("{key}")'
        if sub:
            item = key[:1].upper() + key[1:] + 'Value'
            lines.append(indent + f'struct {item}: KakaV2Payload {{')
            lines.append(indent + '    let raw: Any')
            lines.extend(reply_fields(sub, indent + '    '))
            lines.append(indent + '}')
            if kind.startswith('list') or kind == 'array':
                swift, value = f'[{item}]', f'({field} as? [Any])?.map {{ {item}(raw: $0) }}'
            else:
                swift, value = item, f'{field}.map {{ {item}(raw: $0) }}'
        elif kind in ('integer', 'long'):
            swift, value = 'Int64', f'KakaRemoteClient.userID({field})'
        elif kind in ('bigdecimal', 'double', 'number'):
            swift, value = 'Decimal', f'decimalField("{key}")'
        elif kind == 'boolean':
            swift, value = 'Bool', f'{field} as? Bool'
        elif kind == 'string':
            swift, value = 'String', f'{field} as? String'
        elif kind == 'list<string>':
            swift, value = '[String]', f'{field} as? [String]'
        elif kind.startswith('list') or kind == 'array':
            swift, value = '[Any]', f'{field} as? [Any]'
        else:
            swift, value = 'Any', field
        lines.append(indent + f'var {name}: {swift}? {{ {value} }}')
    return lines


def service(operations):
    lines = ['import Foundation', '',
             'protocol KakaV2Payload {', '    var raw: Any { get }', '    init(raw: Any)', '}',
             '', 'extension KakaV2Payload {',
             '    fileprivate func field(_ name: String) -> Any? {',
             '        guard let value = (raw as? [String: Any])?[name], !(value is NSNull) else { return nil }',
             '        return value', '    }',
             '    fileprivate func decimalField(_ name: String) -> Decimal? {',
             '        if let value = field(name) as? NSNumber { return value.decimalValue }',
             '        guard let text = field(name) as? String else { return nil }',
             '        return Decimal(string: text, locale: Locale(identifier: "en_US_POSIX"))', '    }', '}',
             '', '@MainActor', 'struct KakaV2API {', '    let session: UUID',
             '', '    private func execute<T: KakaV2Payload>(_ request: KakaV2Request) async throws -> T {',
             '        let bytes = try await KakaAccountStore.shared.call(request, session: session)',
             '        try Task.checkCancellation()',
             '        return T(raw: try JSONSerialization.jsonObject(with: bytes, options: [.fragmentsAllowed]))',
             '    }']
    for name, path, _, _, fields, response in operations:
        if path.startswith('/_v2/auth/') or path == '/_v2/config/open':
            continue
        dto = name[:1].upper() + name[1:] + 'Result'
        params, args = [], []
        for key, field, kind, required in fields:
            if '.' in field:
                continue
            swift = swift_type(key, kind)
            if key in OBJECTS:
                swift = swift.replace(OBJECTS[key], 'KakaV2Request.' + OBJECTS[key])
            params.append(f'{key}: {swift}' + ('' if required else '? = nil'))
            args.append(f'{key}: {key}')
        block = ['']
        if response:
            block += [f'    struct {dto}: KakaV2Payload {{', '        let raw: Any']
            block += reply_fields(response, '        ')
            block += ['    }']
        else:
            dto = 'Acknowledgement'
        block += ['    func ' + name + '(' + ', '.join(params) + ') async throws -> ' + dto + ' {',
                  '        try await execute(.' + name + '(' + ', '.join(args) + '))', '    }']
        lines.extend(block)
    lines += ['', '    struct Acknowledgement: KakaV2Payload { let raw: Any }', '}', '']
    return '\n'.join(lines)


def references(sources, name, path):
    paths = [path]
    if path.startswith('/_v2/party/'):
        paths.append(path.removeprefix('/_v2/party/'))
    patterns = [r'\.' + re.escape(name) + r'(?:\s*\(|\.rawValue\b)']
    patterns += ['"' + re.escape(key) + '"' for key in paths]
    command = re.escape(path.split('/')[-1])
    if path.startswith('/_v2/party/music/'):
        patterns.append(r'\b(?:request|mutate)\("' + command + '"')
    elif path.startswith('/_v2/party/seat/'):
        patterns.append(r'\b(?:changeSeat|writeVoiceSeat)\("' + command + '"')
    match = re.compile('|'.join(patterns))
    sites = []
    for file, source in sources.items():
        hit = match.search(source)
        if hit:
            line = source.count('\n', 0, hit.start()) + 1
            sites.append(f'[{file}:{line}](../ios/Kaka/{file}.swift#L{line})')
    return '、'.join(sites) or '仅客户端'


def main():
    if len(sys.argv) != 3:
        raise SystemExit('Usage: import_kaka_api.py TEMPLATE.html ORIGINAL_OPI_V2.html')
    inventory = list(read(Path(sys.argv[1]).read_text(encoding='utf-8')))
    current = production(Path(sys.argv[2]).read_text(encoding='utf-8'))
    additions = set(current).difference(op[1] for op in inventory)
    if additions:
        raise ValueError(f'New routes require product scope review: {sorted(additions)}')
    for index, (name, path, method, title, _, _) in enumerate(inventory):
        if path in current:
            verb, args, response = current[path]
            if verb != method:
                raise ValueError(path)
            inventory[index] = name, path, method, title, args, response
    excluded = {'/_v2/auth/device/login', '/_v2/auth/login/quick',
                '/_v2/party/room/getPartyCallGiftList', '/_v2/user/disturb',
                '/_v2/pay/verifyGooglePurchase', '/_v2/match/pool/list', '/_v2/match/record'}
    excluded.update({'/_v2/task/submitReview', '/_v2/config/ruleConfig', '/_v2/gift/list-by-weight',
                     '/_v2/party/room/getRulePageConfigByAct'})
    excluded.update({'/_v2/im/cost', '/_v2/im/restoreFreeUsageLimit', '/_v2/im/private/unlock',
                     '/_v2/party/music/uploadLocalMusic'})
    excluded.update({'/_v2/discover/anchor/review', '/_v2/agent/getAgentUserList', '/_v2/vip/firstPurchase/popup'})
    excluded_prefixes = ('/_v2/test/', '/_v2/pay/special-offer/', '/_v2/chatcard/', '/_v2/call/',
                         '/_v2/game/', '/_v2/gameRetention/', '/_v2/party/room/game/',
                         '/_v2/party/superWheel/', '/_v2/party/megaJackpot/', '/_v2/party/luckyNumber/',
                         '/_v2/mysteryBox/', '/_v2/ratingPopup/', '/_v2/appstore/evaluation/', '/_v2/luckySlots/')
    ops = [op for op in inventory if op[1] not in excluded and
           (not op[1].startswith(excluded_prefixes) or op[1] == '/_v2/luckySlots/recommendAnchors')]
    code = generate(ops)
    api = service(ops)
    available = [op for op in ops if op[1] in current]
    index = ['# Vava V2 请求索引', '',
             f'正式文档 {len(current)} 条。排除设备登录、快速登录、视频通话、拨号匹配、Android 专用接口、商店评价任务、网页游戏、抽奖玩法、私聊收费、聊天卡、本地音乐上传、测试接口、审核专用目录、限时优惠、VIP 首购弹窗和代充服务商列表后，iOS 保留 {len(available)} 条。另有 {len(ops)-len(available)} 条旧版声明，当前环境不调用。', '',
             '由 `tools/import_kaka_api.py` 读取原模板与正式原名 HTML 快照生成。表中使用业务原名，正式映射由 Supabase 中转从 Secrets 读取。星号表示必填。每行对应一个 Swift 请求构造方法，页面接入进度另见 [后端能力核对](BACKEND_COVERAGE.md)。',
             '', '最后一列链接到各 Swift 文件中首个请求方法、路径或 Party 分发命令的引用，包含后台流程。排除生成的客户端、注释行和单独的枚举比较。仅客户端表示未找到业务引用。源码索引不代表已完成线上联调。',
             '', '| 接口 | 方法 | 原始路径 | Swift | 请求字段 | 引用位置 |', '| --- | --- | --- | --- | --- | --- |']
    sources = {p.stem: re.sub(r'(?m)^[ \t]*//.*$', '', p.read_text(encoding='utf-8'))
               for p in sorted((ROOT/'ios/Kaka').glob('*.swift'))
               if p.stem not in ('KakaV2API', 'KakaV2Request')}
    missing = []
    for name, path, method, title, fields, _ in available:
        args = '、'.join(f"`{f}{'*' if required else ''}`" for _, f, _, required in fields)
        status = references(sources, name, path)
        if status.endswith('仅客户端'):
            missing.append(path)
        index.append(f'| {title} | {method} | `{path}` | `{name}` | {args or "无"} | {status} |')
    index.extend(['', '## 正式文档未提供的旧版声明', ''])
    index.extend(f'- `{path}` {title}' for _, path, _, title, *_ in ops if path not in current)
    (ROOT/'ios/Kaka/KakaV2API.swift').write_text(api, encoding='utf-8')
    (ROOT/'ios/Kaka/KakaV2Request.swift').write_text(code, encoding='utf-8')
    (ROOT/'docs/V2_REQUESTS.md').write_text('\n'.join(index) + '\n', encoding='utf-8')
    print(f"Imported {len(available)} current methods, {len(missing)} without source references")
    if missing:
        print(*missing, sep="\n")


if __name__ == '__main__':
    main()
