# Quitting Time!

A Niblet countdown to the end of the workday. Choose a quitting hour and minute, AM or PM, workdays, and a time zone. Settings are stored in the app configuration.

## Behavior

- Counts down in hours, minutes, and seconds using the selected local time zone.
- Rounds the countdown to the nearest whole second, with no fractional digits.
- Uses a compact two-line footer for the next workday and quitting time.
- Includes a countdown color picker with white, cyan, yellow, green, orange, and pink options.
- Uses Monday through Friday as the default workweek.
- Displays “YOU'RE FREE!” for one minute at quitting time, then counts down to the next selected workday.
- Ticks once per second on the display. Niblet re-renders the app every 30 seconds, and each render supplies a 30-second sequence of one-second frames.
- Shows a prompt if no workdays are selected.

## Status

Niblet CLI validation passes, revision 3 has been uploaded, and the app is waiting for Niblet's catalog review. It will become public if approved.

## Build and preview

With the Niblet CLI installed and authenticated:

```sh
niblet apps validate .
niblet serve .
niblet apps preview . -o preview.webp
```

Inspect the result at native 64×32 resolution before publishing.

## Publish

```sh
niblet auth login
niblet apps push .
niblet apps submit . --public
niblet apps status .
```

Submitting requests a catalog review; it does not mean the app is already public. The listing becomes public after Niblet approves it.

