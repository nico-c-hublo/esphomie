# My Personal ESPHome Projects

This repository contains my personal projects using ESPHome, an open-source framework for building custom firmware for ESP8266/ESP32 devices.

## Projects

### Project Alarm Panel

This is an attemps to create a DIY alarm panel to control Home assistant Alarmo service.

### Project Climate (boiler interface)

`climate.yaml`: an ESP32 + relay replacing the boiler's room-thermostat dry contact. Heating is regulated in Home Assistant (Versatile Thermostat + Zigbee TRVs); the ESP exposes a "heating demand" switch with a watchdog that turns the boiler off when Home Assistant stops confirming the demand. See [docs/chauffage.md](docs/chauffage.md). Local interface: a 3-LED traffic-light module for permanent status, plus an on-demand SH1106 OLED screen driven by a rotary encoder (rooms, 24 h history, manual boost; off after 30 s to avoid burn-in). A printable two-compartment enclosure (230 V / low voltage) is in `hardware/boitier_chaudiere.scad`, see [docs/boitier.md](docs/boitier.md).

## Getting Started

To get started with these projects, follow the steps below:

1. Clone this repository to your local machine.
2. Install ESPHome by following the official documentation.
3. Open the project folder in your preferred code editor.
4. Customize the configuration files according to your needs.
5. Compile and upload the firmware to your ESP8266/ESP32 device.
6. Enjoy your personalized ESPHome project!

## Contributing

If you have any suggestions or improvements for these projects, feel free to open an issue or submit a pull request. Your contributions are highly appreciated!

## License

This repository is licensed under the [GNU GPL v3 License](LICENSE).
