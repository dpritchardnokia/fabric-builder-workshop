# Fabric-Builder partner workshop: lab environment

Run the workshop labs in your browser. Nothing to install, any Mac or Windows laptop.

[![Open in GitHub Codespaces](https://github.com/codespaces/badge.svg)](https://codespaces.new/dpritchardnokia/fabric-builder-workshop?quickstart=1)

Machine: 4 cores, 16 GB RAM, which runs up to 5 SR Linux switches. With a free personal GitHub
account a 4-hour workshop uses about 16 of the 120 free core hours you get each month.

## Before the workshop (Lab 0, about 10 minutes)

1. Sign in to GitHub (create a free account at github.com if you don't have one).
2. Click **Open in GitHub Codespaces** above, then **Create codespace**. It opens VS Code in your browser.
3. In the terminal at the bottom, run:

   ```bash
   ./check.sh
   ```

   Every line should start with `OK`.
4. Close the browser tab. The codespace stops on its own after 30 minutes idle and is kept for later.
   On the day, reopen it from [github.com/codespaces](https://github.com/codespaces).

## On the day (Lab 5)

1. In Fabric-Builder, download the Containerlab export (Designer > Export) and the configs
   (Implementation > Config > SR Linux > Download all configs).
2. Drag both files from your laptop into the `exports` folder in the Explorer panel on the left.
   If older exports are already there, the newest ones are used.
3. In the terminal:

   ```bash
   ./build-lab.sh            # up to 5 switches: both spines and one leaf of each model
   ./build-lab.sh --full     # every switch (needs more than a 4-core codespace)
   ./build-lab.sh --example  # the facilitator's example files, if yours don't work
   ```

4. Log in to a switch: `ssh admin@leaf-01` (no password; if asked, `NokiaSrl1!`).
5. To start over: `./reset-lab.sh` stops the lab and empties `exports`.

## What's in here

| File | Purpose |
| --- | --- |
| `.devcontainer/devcontainer.json` | Containerlab 0.83.0 dev container, 4 cores / 16 GB |
| `lab.env` | SR Linux image tag, the most switches to start, and the light-lab list |
| `check.sh` | Lab 0 check, pulls the SR Linux image |
| `build-lab.sh` | Builds the lab from your exports and deploys it |
| `reset-lab.sh` | Stops the lab and clears `exports` so you can start again |
| `save-example.sh` | Facilitator: saves the current exports as the workshop example and pushes it |
| `fb2clab.py` | Joins the Designer topology and Implementation configs |
| `exports/` | Your Fabric-Builder files go here |
| `examples/` | The example design, plus the facilitator's fallback configs |

About cost: GitHub sets your Codespaces spending limit to $0 by default,
so a codespace stops instead of charging you when the free hours run out.

## For the facilitator: after each Fabric-Builder release

1. Hard-refresh fabric-builder.com and check the version in the footer.
2. Open the example design. Download Designer > Export > Containerlab, then Send to Implementation
   (choose Replace) and download Config > SR Linux > Download all configs.
3. In a codespace: `./reset-lab.sh`, drag both files into `exports`, run `./build-lab.sh`.
   There should be no NOTE about an older release, and every switch it starts should come up.
4. Run `./save-example.sh`. It refuses configs from an older release, then saves and pushes.
