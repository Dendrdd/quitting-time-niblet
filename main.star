load("encoding/json.star", "json")
load("render.star", "render")
load("schema.star", "schema")
load("time.star", "time")

def get_schema():
    return schema.Schema(
        version = "1",
        fields = [
            schema.Color(
                id = "countdown_color",
                name = "Countdown color",
                desc = "Choose the color used for the countdown digits.",
                icon = "palette",
                default = "#FFFFFF",
                palette = ["#FFFFFF", "#35D7E8", "#FFD447", "#B7F34A", "#FF7A36", "#FF4FA3"],
            ),
            schema.Text(
                id = "quit_hour",
                name = "Quitting hour",
                desc = "Enter an hour from 1 to 12.",
                icon = "clock",
                default = "5",
            ),
            schema.Text(
                id = "quit_minute",
                name = "Quitting minute",
                desc = "Enter minutes from 0 to 59.",
                icon = "clock",
                default = "0",
            ),
            schema.Toggle(
                id = "quit_pm",
                name = "PM",
                desc = "Turn off for an AM quitting time.",
                icon = "clock",
                default = True,
            ),
            schema.Toggle(id = "monday", name = "Monday", desc = "Count down on Mondays.", icon = "calendarDay", default = True),
            schema.Toggle(id = "tuesday", name = "Tuesday", desc = "Count down on Tuesdays.", icon = "calendarDay", default = True),
            schema.Toggle(id = "wednesday", name = "Wednesday", desc = "Count down on Wednesdays.", icon = "calendarDay", default = True),
            schema.Toggle(id = "thursday", name = "Thursday", desc = "Count down on Thursdays.", icon = "calendarDay", default = True),
            schema.Toggle(id = "friday", name = "Friday", desc = "Count down on Fridays.", icon = "calendarDay", default = True),
            schema.Toggle(id = "saturday", name = "Saturday", desc = "Count down on Saturdays.", icon = "calendarDay", default = False),
            schema.Toggle(id = "sunday", name = "Sunday", desc = "Count down on Sundays.", icon = "calendarDay", default = False),
            schema.Location(
                id = "location",
                name = "Time zone",
                desc = "Choose the location used for the countdown.",
                icon = "locationDot",
            ),
        ],
    )

def _screen(title, timer, footer_first, footer_second, title_color, timer_color, delay = 1000):
    children = [
        render.Text(
            content = title,
            font = "CG-pixel-3x5-mono",
            color = title_color,
        ),
        render.Text(
            content = timer,
            font = "5x8",
            color = timer_color,
        ),
        render.Text(
            content = footer_first,
            font = "CG-pixel-3x5-mono",
            color = "#A7B0BE",
        ),
    ]
    if footer_second != "":
        children.append(
            render.Text(
                content = footer_second,
                font = "CG-pixel-3x5-mono",
                color = "#A7B0BE",
            ),
        )
    return render.Root(
        delay = delay,
        child = render.Box(
            width = 64,
            height = 32,
            color = "#000000",
            child = render.Column(
                children = children,
                expanded = True,
                main_align = "space_evenly",
                cross_align = "center",
            ),
        ),
    )

def _setting_number(value, fallback, minimum, maximum):
    if not value.isdigit():
        return fallback
    parsed = int(value)
    if parsed < minimum or parsed > maximum:
        return fallback
    return parsed

def _pad2(value):
    text = str(value)
    if len(text) == 1:
        return "0" + text
    return text

def main(config):
    raw_location = config.get("location")
    location = None
    if type(raw_location) == "string":
        location = json.decode(raw_location, default = None)
    elif type(raw_location) == "dict":
        location = raw_location

    timezone = config.get("$tz", "America/Chicago")
    if type(location) == "dict":
        timezone = location.get("timezone") or timezone
    valid_timezones = [
        "America/Anchorage", "America/Chicago", "America/Denver",
        "America/Detroit", "America/Indiana/Indianapolis", "America/Los_Angeles",
        "America/New_York", "America/Phoenix", "America/Puerto_Rico",
        "Pacific/Honolulu",
    ]
    if timezone not in valid_timezones:
        timezone = "America/Chicago"

    now = time.now().in_location(timezone)
    countdown_color = config.get("countdown_color") or "#FFFFFF"
    hour_12 = _setting_number(config.get("quit_hour", "5"), 5, 1, 12)
    minute = _setting_number(config.get("quit_minute", "0"), 0, 0, 59)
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
        return _screen("QUITTING TIME!", "--:--:--", "SET A", "WORKDAY", "#FFD447", countdown_color)

    # Niblet refreshes apps at 30 seconds or longer. Render a 30-frame,
    # one-second sequence locally so the displayed countdown still ticks
    # every second between app refreshes.
    # Build the calendar once per render rather than once per second.
    # A 30-second render can cross midnight, so include one extra day.
    candidates = []
    today_by_date = {}
    for day_offset in range(0, 9):
        candidate = time.time(
            year = now.year,
            month = now.month,
            day = now.day + day_offset,
            hour = hour,
            minute = minute,
            second = 0,
            location = timezone,
        )
        weekday = candidate.format("Monday")
        today_by_date[candidate.format("2006-01-02")] = (candidate, weekday)
        if workdays[weekday]:
            candidates.append(candidate)

    frames = []
    for second_offset in range(0, 30):
        frame_now = now + second_offset * time.second
        today_quit, today_weekday = today_by_date[frame_now.format("2006-01-02")]
        if frame_now >= today_quit:
            since_quit = frame_now - today_quit
            if since_quit.seconds < 60 and workdays[today_weekday]:
                frames.append(_screen("QUITTING TIME!", "YOU'RE FREE!", "GO ENJOY", "IT", "#B7F34A", countdown_color))
                continue

        next_quit = None
        for candidate in candidates:
            if candidate > frame_now:
                next_quit = candidate
                break

        if next_quit == None:
            frames.append(_screen("QUITTING TIME!", "--:--:--", "CHECK YOUR", "DAYS", "#FFD447", countdown_color))
            continue

        # Keep the display to whole seconds, rounded up/down at the midpoint.
        remaining = int((next_quit - frame_now).seconds + 0.5)
        hours = remaining // 3600
        minutes = (remaining % 3600) // 60
        seconds = remaining % 60
        countdown = _pad2(hours) + ":" + _pad2(minutes) + ":" + _pad2(seconds)
        period = "PM" if config.bool("quit_pm", True) else "AM"
        footer_first = "NEXT: " + next_quit.format("Mon").upper()
        footer_second = str(hour_12) + ":" + _pad2(minute) + " " + period
        frames.append(_screen("QUITTING TIME!", countdown, footer_first, footer_second, "#35D7E8", countdown_color))
    return frames

