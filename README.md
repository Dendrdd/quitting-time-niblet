# Quitting Time!

A Niblet countdown to the end of the workday. Choose a quitting hour and minute, AM or PM, workdays, and a time zone. Settings are stored in the app configuration.

## Behavior

- Counts down in hours, minutes, and seconds using the selected local time zone.
- Uses Monday through Friday as the default workweek.
- Displays “YOU'RE FREE!” for one minute at quitting time, then counts down to the next selected workday.
- Refreshes once per second.
- Shows a prompt if no workdays are selected.

## Status

Initial implementation is in place. Niblet CLI validation, native-resolution preview, and catalog submission are still pending.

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

