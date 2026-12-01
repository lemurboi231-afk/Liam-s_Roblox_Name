# Liam's Roblox Game: Jupiter Mission 2011

A round-based survival game inspired by the "Jupiter Incident 2011" meme. Your crew is
stuck on a spaceship falling toward Jupiter, and the ship is full of living **keys** that
hunt you down. Fix 3 generators to power the escape pod, then get to the pod before the
keys catch you or the ship falls into Jupiter.

The crew are made-up parody characters (like **Fast**, **Cheese**, **O. Algo** and
**Captain Kick**), each with their own colors, hats and nametag. Fast runs faster, and
Cheese is very, very large.

## How to play

1. Everyone waits in the **lobby** (the floating platform) until the countdown ends.
2. You get sent to the ship and given a random crew role.
3. After a few seconds, the **keys wake up**. When your screen pulses red, one is close!
4. Find the 3 red **generators** and hold **E** to repair them.
5. When all 3 are fixed, the red door to the **Escape Pod** opens. Run into the pod to escape.
6. Orange boxes are **black box recordings**. Press **E** to hear what happened on the ship.

## Where the game code is

| File | What it does |
| --- | --- |
| `src/shared/Config.luau` | All the numbers: round length, how fast keys are, how many keys, and more |
| `src/shared/Crew.luau` | The crew characters: names, colors, hats, speed and size. Add your own here! |
| `src/shared/Logs.luau` | The black box recordings. Write your own lore here |
| `src/server/MapBuilder.luau` | Builds the lobby, the ship and Jupiter out of code |
| `src/server/KeyMonster.luau` | The key monsters and how they chase players |
| `src/server/RoundManager.luau` | The lobby, rounds, generators, escape pod and results |
| `src/server/CrewOutfits.luau` | Dresses players up as their crew character |
| `src/client/main.client.luau` | The stuff on your screen: timer, messages, logs, red danger glow |

The whole map is built by code when the game starts, so you don't need to build anything
in Studio. If your place has the default Baseplate and SpawnLocation, the game moves them
out of the way while playing (your saved place isn't changed).

The game's code lives in this repository. **Rojo** copies it into Roblox Studio for you,
so whenever new code is added here you just pull it down and it appears in Studio.

## What's in here

| Folder | Where it shows up in Roblox Studio | What it's for |
| --- | --- | --- |
| `src/server` | ServerScriptService > Server | Code that runs on the game server |
| `src/client` | StarterPlayer > StarterPlayerScripts > Client | Code that runs on each player's computer |
| `src/shared` | ReplicatedStorage > Shared | Code both sides can use |

`default.project.json` is the map that tells Rojo where each folder goes.

File names matter: `something.server.luau` becomes a Script, `something.client.luau`
becomes a LocalScript, and plain `something.luau` becomes a ModuleScript.

## One-time setup

You only do these steps once.

### 1. Get the code onto your computer (GitHub Desktop)

1. Install [GitHub Desktop](https://desktop.github.com/) and sign in with your GitHub account.
2. Click **File > Clone repository**.
3. Pick **Liam-s_Roblox_Name** from the list, choose a folder to save it in, and click **Clone**.

### 2. Install VS Code and the Rojo extension

The easiest way to get Rojo is through VS Code, a free code editor.

1. Install [Visual Studio Code](https://code.visualstudio.com/).
2. Open VS Code, click the **Extensions** icon on the left (four little squares),
   search for **Rojo**, and install **Rojo - Roblox Studio Sync** by evaera.
   It installs Rojo itself for you.
3. (Nice to have) Also install **Luau Language Server** by JohnnyMorganz.
   It colors the code and catches typos.

### 3. Install the Rojo plugin in Roblox Studio

1. In VS Code, click **File > Open Folder** and open the folder you cloned in step 1.
2. Press `Ctrl+Shift+P` (`Cmd+Shift+P` on Mac), type **Rojo: Open menu**, and press Enter.
3. In the Rojo menu, click **Install Roblox Studio plugin**.
4. Restart Roblox Studio if it was open.

## Every time you work on the game

1. **Get the latest code.** Open GitHub Desktop and click **Fetch origin**, then **Pull origin**
   if it shows up.
2. **Start Rojo.** In VS Code (with the game folder open), press `Ctrl+Shift+P`,
   choose **Rojo: Open menu**, and click the play button next to `default.project.json`.
   This is the same as running `rojo serve` in a terminal.
3. **Connect Studio.** Open your place in Roblox Studio, go to the **Plugins** tab,
   click **Rojo**, and click **Connect**.
4. **Check it works.** Press **Play** in Studio. You should appear on the lobby platform
   with a countdown at the top of the screen. The **Output** window (View > Output)
   should say:

   ```
   [Jupiter] Building the ship...
   [Jupiter] Ship ready. Starting the mission loop.
   ```

   To test with more than one player, go to the **Test** tab, set the players number
   to 2 or 3, and click **Start**.

While Rojo is connected, any change to the files in `src/` shows up in Studio right away.

## Good to know

- **Edit code in the files, not in Studio.** Rojo copies from the files into Studio.
  If you change a synced script inside Studio, Rojo will overwrite it next time.
- **Build the world in Studio as normal.** Parts, terrain, models and lighting are not
  managed by Rojo here, so keep saving your place in Studio (File > Save to Roblox)
  like you usually would.
