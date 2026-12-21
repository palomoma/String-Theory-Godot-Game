FROM python:3.12-slim-bookworm AS export
ARG GODOT_VERSION=4.8-stable
RUN apt-get update && apt-get install -y --no-install-recommends ca-certificates curl unzip fontconfig \
    && rm -rf /var/lib/apt/lists/*
WORKDIR /game
RUN curl --fail --location --retry 3 "https://github.com/godotengine/godot-builds/releases/download/${GODOT_VERSION}/Godot_v${GODOT_VERSION}_linux.x86_64.zip" -o /tmp/godot.zip \
    && unzip -p /tmp/godot.zip "Godot_v${GODOT_VERSION}_linux.x86_64" > /usr/local/bin/godot \
    && chmod +x /usr/local/bin/godot && rm /tmp/godot.zip \
    && curl --fail --location --retry 3 "https://github.com/godotengine/godot-builds/releases/download/${GODOT_VERSION}/Godot_v${GODOT_VERSION}_export_templates.tpz" -o /tmp/templates.tpz \
    && mkdir -p "/root/.local/share/godot/export_templates/$(printf "%s" "$GODOT_VERSION" | tr "-" ".")" \
    && unzip -p /tmp/templates.tpz templates/web_nothreads_release.zip > "/root/.local/share/godot/export_templates/$(printf "%s" "$GODOT_VERSION" | tr "-" ".")/web_nothreads_release.zip" \
    && rm /tmp/templates.tpz
COPY godot_project/ godot_project/
RUN mkdir web_build \
    && godot --headless --path godot_project --editor --import --quit \
    && godot --headless --path godot_project --export-release Web ../web_build/index.html \
    && test -s web_build/index.wasm && test -s web_build/index.pck

FROM python:3.12-slim-bookworm
WORKDIR /game
COPY --from=export /game/web_build/ web_build/
COPY python_lab/thermo_engine/ python_lab/thermo_engine/
USER 65534:65534
ENV HOST=0.0.0.0 PORT=10000 PYTHONPATH=/game/python_lab
CMD ["python", "-m", "thermo_engine.web_server"]
