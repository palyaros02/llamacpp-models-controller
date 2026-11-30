# llama.cpp models Plasma controller

A compact KDE Plasma 6 widget for controlling models exposed by a llama.cpp router server.

## Features

- Discovers models through `GET /models`.
- Shows loaded, sleeping, loading, unloaded, and error states.
- Loads and unloads models from the widget.
- Click a loaded or sleeping model to unload it. Click a loading model to cancel startup.
- Adapts to desktop, horizontal panel, and vertical panel layouts.
- Provides configurable server URL, API key, and polling interval.

## Requirements

- KDE Plasma 6.0 or newer.
- A recent llama.cpp router server started with model presets.
- Network access from Plasma to the configured server URL.
- An API key if the server requires one.

The widget uses these llama.cpp endpoints:

- `GET /models`
- `POST /models/load`
- `POST /models/unload`

## Install

Download the `.plasmoid` file from the latest release, then install it with Plasma's **Install Widget From Local File** action or from a terminal:

```bash
kpackagetool6 --type Plasma/Applet --install ./llamacpp-models-plasma-controller-1.3.3.plasmoid
```

Add **llama.cpp models Plasma controller** to the desktop or a panel and open its settings to enter the server URL and API key.

## Build a package

Run:

```bash
./scripts/package.sh
```

The `.plasmoid` archive and its SHA-256 checksum are written to `dist/`.

## Development install

Install or update directly from the source directory:

```bash
kpackagetool6 --type Plasma/Applet --install .
kpackagetool6 --type Plasma/Applet --upgrade .
```

Restart Plasma after an update if the existing widget instance does not reload automatically:

```bash
systemctl --user restart plasma-plasmashell.service
```

## Security

The API key is stored in the standard Plasma widget configuration. The settings page masks it visually, but it is not encrypted at rest. Do not publish a package containing a real key as its default value.

## License

MIT
