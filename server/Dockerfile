FROM swift:6.2-noble AS build
WORKDIR /src
COPY Package.* ./
RUN swift package resolve
COPY Sources ./Sources
RUN swift build -c release --product KakaVerse --static-swift-stdlib

FROM ubuntu:24.04
RUN apt-get update && apt-get install -y --no-install-recommends ca-certificates libcurl4t64 libxml2 libatomic1 libstdc++6 libzstd1 \
    && rm -rf /var/lib/apt/lists/*
COPY --from=build /src/.build/release/KakaVerse /usr/local/bin/KakaVerse
USER 65532:65532
EXPOSE 8080
ENTRYPOINT ["/usr/local/bin/KakaVerse", "serve", "--env", "production", "--hostname", "0.0.0.0", "--port", "8080"]
