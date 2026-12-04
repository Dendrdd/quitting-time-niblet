load("render.star", "render")
load("schema.star", "schema")
load("time.star", "time")


def get_schema():
    return schema.Schema(
        version = "1",
        fields = [
            schema.Number(
                id = "quit_hour",
                name = "Quitting hour",
                desc = "Hour on a 12-hour clock.",
                default = 5,
                min = 1,
                max = 12,
                step = 1,
            ),
            schema.Number(
                id = "quit_minute",
                name = "Quitting minute",
                desc = "Minute past the hour.",
                default = 0,
                min = 0,
                max = 59,
                step = 1,
            ),
            schema.Toggle(
                id = "quit_pm",
                name = "PM",
                desc = "Turn off for an AM quitting time.",
                default = True,
            ),
            schema.Toggle(id = "monday", name = "Monday", default = True),
            schema.Toggle(id = "tuesday", name = "Tuesday", default = True),
            schema.Toggle(id = "wednesday", name = "Wednesday", default = True),
            schema.Toggle(id = "thursday", name = "Thursday", default = True),
            schema.Toggle(id = "friday", name = "Friday", default = True),
            schema.Toggle(id = "saturday", name = "Saturday", default = False),
            schema.Toggle(id = "sunday", name = "Sunday", default = False),
            schema.Location(
                id = "location",
                name = "Time zone",
                desc = "Choose the location used for the countdown.",
            ),
        ],
    )


def _screen(title, timer, footer, color = "#35D7E8", delay = 1000):
    return render.Root(
        delay = delay,
        child = render.Box(
            width = 64,
            height = 32,
            color = "#000000",
            child = render.Column(
                children = [
                    render.Text(
                        content = title,
                        font = "CG-pixel-3x5-mono",
                        color = color,
                    ),
                    render.Text(
                        content = timer,
                        font = "5x7",
                        color = "#FFFFFF",
                    ),
                    render.Text(
                        content = footer,
                        font = "CG-pixel-3x5-mono",
                        color = "#A7B0BE",
                    ),
                ],
                expanded = True,
                main_align = "center",
                cross_align = "center",
            ),
        ),
    )


def main(config):
    location = config.get("location")
    timezone = config.get("$tz", "America/Chicago")
    if location:
        timezone = location.get("timezone") or timezone

    now = time.now().in_location(timezone)
    hour_12 = int(config.get("quit_hour", "5"))
    minute = int(config.get("quit_minute", "0"))
    hour = hour_12 % 12
    if config.bool("quit_pm", True):
        hour += 12

    workdays = {
        "Monday": config.bool("monday", True),
        "Tuesday": config.bool("tuesday", True),
        "Wednesday": config.bool("wednesday", True),
        "Thursday": config.bool("thursday", True),
        "Friday": config.bool("friday", True),
        "Saturday": config.bool("saturday", False),
        "Sunday": config.bool("sunday", False),
    }
    has_workday = False
    for day_name in workdays:
        if workdays[day_name]:
            has_workday = True
    if not has_workday:
        return _screen("QUITTING TIME!", "--:--:--", "SET A WORKDAY", "#FFD447")

    # Niblet refreshes apps at 30 seconds or longer. Render a 30-frame,
    # one-second sequence locally so the displayed countdown still ticks
    # every second between app refreshes.
    frames = []
    for second_offset in range(0, 30):
        frame_now = now + second_offset * time.second
        today_quit = time.time(
            year = frame_now.year,
            month = frame_now.month,
            day = frame_now.day,
            hour = hour,
            minute = minute,
            second = 0,
            location = timezone,
        )
        if frame_now >= today_quit:
            since_quit = frame_now - today_quit
            if since_quit.seconds < 60 and workdays[frame_now.format("Monday")]:
                frames.append(_screen("QUITTING TIME!", "YOU'RE FREE!", "GO ENJOY IT", "#B7F34A"))
                continue

        next_quit = None
        for day_offset in range(0, 8):
            candidate = time.time(
                year = frame_now.year,
                month = frame_now.month,
                day = frame_now.day + day_offset,
                hour = hour,
                minute = minute,
                second = 0,
                location = timezone,
            )
            weekday = candidate.format("Monday")
            if workdays[weekday] and candidate > frame_now:
                next_quit = candidate
                break

        if next_quit == None:
            frames.append(_screen("QUITTING TIME!", "--:--:--", "CHECK YOUR DAYS", "#FFD447"))
            continue

        remaining = (next_quit - frame_now).seconds
        hours = remaining // 3600
        minutes = (remaining % 3600) // 60
        seconds = remaining % 60
        countdown = "%02d:%02d:%02d" % (hours, minutes, seconds)
        footer = "NEXT: %s %d:%02d %s" % (
            next_quit.format("Mon").upper(),
            hour_12,
            minute,
            "PM" if config.bool("quit_pm", True) else "AM",
        )
        frames.append(_screen("QUITTING TIME!", countdown, footer))
    return frames

