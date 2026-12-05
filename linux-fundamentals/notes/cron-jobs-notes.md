# Cron Jobs — Scheduling Scripts

## What is Cron?
Cron is a scheduler built into Linux. You give it a command and a time,
and it runs the command automatically, every time, with nobody at the keyboard.

```
Without cron: backup script exists, but you must remember to run it.
              You forget on a busy Friday, and the server breaks on Saturday.

With cron:    backup script runs at 2am every day.
              You never think about it again.
```

Cron is for scripts that run once and exit (backups, reports, cleanup).
Do NOT schedule a script with a `while true` loop in cron. Cron would start
a new copy every time, and copies would pile up. Run monitors in tmux or
as a systemd service instead.

---

## The Five Time Fields
```
*  *  *  *  *   command
│  │  │  │  │
│  │  │  │  └── day of week  (0-7, where 0 and 7 are both Sunday)
│  │  │  └───── month        (1-12)
│  │  └──────── day of month (1-31)
│  └─────────── hour         (0-23, 24-hour time)
└────────────── minute       (0-59)
```
A `*` means "every". Five stars = every minute of every hour of every day.

Memory aid: the order runs smallest to largest unit, then day of week last.

---

## The Four Symbols
```
5        a specific value      → at minute 5
*        every value           → every minute
*/N      a step                → every N (only for "every N")
1-5      a range               → Monday to Friday
1,15     a list                → the 1st and the 15th
```

---

## THE RULE I KEPT GETTING WRONG: when to use the slash
The slash never stands alone. It only follows a `*` or a range.

```
"at 9:15pm"          → 15 21        plain numbers, NO slash
"every 20 minutes"   → */20         the only kind of question that needs /
"on Tuesday"         → 2            plain number
```

Test to run on every question:
  Does it say "every N minutes" or "every N hours"?
    YES → use */N in that field
    NO  → it names a time or a day, so use plain numbers

---

## How to Fill the Fields (left to right)
Put `*` in any field the question does not mention.

```
Question: "Every Friday at 5:00pm"

minute        → 0     (5:00 means minute 0)
hour          → 17    (5pm = 17 in 24-hour time)
day of month  → *     (not mentioned)
month         → *     (not mentioned)
day of week   → 5     (Friday)

Result: 0 17 * * 5
```

---

## Schedule Examples
```
30 6 * * *        every day at 6:30am
*/10 * * * *      every 10 minutes
*/15 * * * *      every 15 minutes
0 */2 * * *       every 2 hours, on the hour
0 17 * * 5        every Friday at 5:00pm
0 0 1 * *         midnight on the 1st of every month
0 3 15 * *        3:00am on the 15th of every month
0 8 * * 1-5       8:00am, Monday to Friday
0 8,20 * * *      8:00am and 8:00pm every day
30 10 * * 6,7     10:30am on Saturday and Sunday
15 21 * * *       every day at 9:15pm
5 4 * * *         every day at 4:05am
30 14 * * 3       every Wednesday at 2:30pm
*/30 9-17 * * 1-5 every 30 minutes from 9:00 to 17:30, Monday to Friday
```

Note on the last one: hours 9-17 cover up to 17:59, so the last run is 5:30pm.

---

## Traps to Remember
1. A plain number means "at that value", not "every". `10 * * * *` runs once
   an hour at minute 10. For every 10 minutes use `*/10 * * * *`.
2. Midnight is hour `0`, not `23`.
3. Day of month starts at 1. A `0` there is rejected.
4. If BOTH day-of-month and day-of-week are set, cron runs the job when
   EITHER matches. Leave the weekday as `*` unless you mean it.
5. Spaces matter. `* /7` is two fields, not one.
6. A minute that has already passed today will not fire until tomorrow.
7. Check your schedule at crontab.guru before you trust it.

---

## The Commands
```bash
crontab -e      # edit your cron jobs (do NOT use sudo unless the job needs root)
crontab -l      # list your cron jobs
crontab -r      # remove ALL your cron jobs, with NO confirmation. Careful!
```
Without sudo, the job runs as you and the files it creates belong to you.
With sudo, the job runs as root and the files belong to root.

---

## Cron Runs in a Bare Environment
Cron starts jobs with almost nothing set up:
- No `~`, and no knowing which folder you are in
- A tiny PATH
- No terminal, so output has nowhere to appear
- It uses /bin/sh, not bash

So ALWAYS use full absolute paths, in the crontab line and inside the script.

```
Fails:   0 2 * * * backup.sh
Works:   0 2 * * * /home/abraham/devops-learning/bash-scripting/scripts/backup.sh
```

Find a script's full path with:
```bash
realpath backup.sh
```

---

## Capturing Output: >> file 2>&1
```
0 2 * * * /full/path/script.sh >> /home/abraham/backup/cron.log 2>&1
```
- `>> file` appends normal output (channel 1) to the file
- `2>&1` sends errors (channel 2) to wherever channel 1 is going
- Without `2>&1`, a failing job fails silently, and you find out when you
  need the backup
- `2>&1` must come AFTER the `>>` part
- Keep cron.log separate from the script's own log

---

## Testing a Cron Job Without Waiting Until 2am
1. Run the script by hand first. If it fails by hand, it will fail in cron.
2. Run `date` and pick a minute at least TWO minutes ahead.
3. `crontab -e` and set that minute and hour, then `crontab -l` to confirm.
4. Wait for that minute to pass, then check the output and logs.
5. Change the time back to the real schedule. Confirm with `crontab -l`.
   Otherwise the job fires at the odd time every day.

Signs a cron run succeeded:
- A new archive or output file exists
- cron.log shows your script's output
- The timestamp seconds are :00 or :01. Cron starts jobs at the top of the
  minute, so this is a cron fingerprint. Manual runs have random seconds.

---

## Debugging a Failed Cron Job
```bash
systemctl is-active cron                      # is cron running?
journalctl -u cron --since "10 minutes ago"   # what did cron start, any errors?
cat /home/abraham/backup/cron.log             # what did the job print?
```

What the messages in cron.log mean:
```
/bin/sh: 1: /path/script.sh: not found   → wrong path in the crontab line
Permission denied                         → script is not executable (chmod +x)
file is empty                             → job has not fired yet, or output is lost
                                            (check 2>&1 is present)
```
Compare the crontab path with `realpath` output character by character.
Another cause of "not found" is Windows line endings in the shebang line.
Check with: `head -1 script.sh | cat -A`  (a bad line shows ^M before the $)

My own real case:
  failed:  /home/abraham/devops-learning/scripts/backup.sh
  working: /home/abraham/devops-learning/bash-scripting/scripts/backup.sh
  The failed line was missing the bash-scripting/ folder.

---

## Cron Does Not Catch Up
Cron only runs jobs while the machine is on. If the laptop is off or
suspended at 2am, that day's job is skipped silently. Servers stay on, so
this matters mainly on a laptop.

---

## Writing Scripts That Work Well in Cron
- Use absolute paths for everything
- Use `tar -czf`, not `-czvf`. Verbose output floods the cron log
- Put the date AND the seconds in filenames. Minutes alone can make two
  runs in one minute overwrite each other, while the log claims two backups
- Put the log line AFTER the command that could fail. With `set -e`, the line
  only runs if the command succeeded, so the log cannot lie
- Check the log agrees with the disk:
    wc -l backup.log             # lines in the log
    ls backup/*.tar.gz | wc -l   # archives on disk
  Both numbers should match
- Test by hand, then by cron with a near-future time, then set the real time

---

## Quick Reference Card
```
minute hour day-of-month month day-of-week  command
  0-59  0-23    1-31      1-12    0-7

*      every value
*/N    every N (steps only, never alone)
1-5    range
1,15   list

crontab -e    edit        crontab -l    list        crontab -r    remove all

command >> /path/cron.log 2>&1     capture output AND errors
```

---

## My Key Insights
- A plain number means "at"; the slash means "every N" and never stands alone
- Fill fields left to right, with * for anything not mentioned
- Cron needs full absolute paths for the script and the log
- `2>&1` makes errors visible; without it, jobs fail silently
- `not found` in cron.log means check the path first
- Test a cron job two minutes ahead, then put the real time back
- Cron-started runs have timestamp seconds of :00 or :01
- A log is only worth trusting if it agrees with the disk
- Cron skips runs while the machine is off
- Never schedule a script with a while true loop
