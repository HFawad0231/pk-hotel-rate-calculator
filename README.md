# pk-hotel-rate-calculator

A lightweight Sinatra web app that calculates room rates across all Alnoor Escapes properties — accounting for season, room type, nights, and guest count — and generates a pre-filled WhatsApp inquiry link with the full quote. No database, no booking engine: staff use it to quote a guest in seconds, and guests can self-qualify a price before ever messaging.

## Setup

```bash
git clone https://github.com/HFawad0231/pk-hotel-rate-calculator.git
cd pk-hotel-rate-calculator
bundle install
ruby app.rb
```

Open [http://localhost:4567](http://localhost:4567).

> **Note on native gems:** this app intentionally avoids gems that need a C build toolchain (no `puma`, no the native `json` extension) so it runs anywhere a plain Ruby install is available — including locked-down Windows machines without a C compiler. It uses WEBrick (pure Ruby) as the dev server and `json_pure` to shadow the native `json` extension. If you deploy somewhere with a full build environment (Render, Railway, most Linux hosts), you can swap `webrick` back for `puma` in the `Gemfile` for better production performance — both work identically for this app.

## Updating pricing

All rates, rooms, properties, and seasonal rules live in [`data/rates.json`](data/rates.json). Edit it directly — no code changes needed:

- `properties[].rooms[]` — `base_price` is the per-night rate in PKR, `max_guests` is informational (shown in the dropdown), and the actual extra-guest surcharge kicks in above 2 guests regardless of room.
- `seasons` — maps calendar months to a multiplier applied to the base rate. Add/edit a season's `months` array to change which months it covers.
- `extra_guest_charge` — flat PKR/night charged per guest above 2.

Restart the app (`ruby app.rb`) after editing for changes to take effect.

## How a quote is calculated

```
nights = checkout - checkin
season_multiplier = season covering checkin's month
base  = room.base_price * nights * season_multiplier
extra = max(0, guests - 2) * extra_guest_charge * nights
total = base + extra
```

The result page links straight to `wa.me/<property-whatsapp-number>` with the full quote pre-filled as the message text, so guests land directly in a chat ready to send.

## Deploying

**Render** (free tier):
1. Push this repo to your own GitHub account.
2. New → Web Service → connect the repo.
3. Build command: `bundle install`. Start command: `bundle exec ruby app.rb -p $PORT -o 0.0.0.0`.

**Railway** (free tier):
1. New Project → Deploy from GitHub repo.
2. Railway auto-detects the Gemfile and runs `bundle install`.
3. Set the start command to `bundle exec ruby app.rb -p $PORT -o 0.0.0.0`.

## Screenshot

```
┌─────────────────────────────────────┐
│  Alnoor Escapes                     │
│  INSTANT ROOM RATE CALCULATOR       │
│                                      │
│  Property   [ Prestige by Alnoor ▾] │
│  Room Type  [ Executive Suite    ▾] │
│  Check-in   [ 2026-07-10         ]  │
│  Check-out  [ 2026-07-13         ]  │
│  Guests     [ 4                  ]  │
│                                      │
│  [        Calculate Rate         ]  │
└─────────────────────────────────────┘
```

## License

MIT — see [LICENSE](LICENSE).
