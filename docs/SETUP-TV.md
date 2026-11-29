# Setting up the TV for debugging

This is the one-time setup on the TV. It takes about two minutes and uses only the TV remote. Nothing changes on the
TV until the agent asks you to accept the computer.

Requirements for the TV are in the [README](../README.md#requirements). Works with Android TV and Google TV. Not with
Samsung Tizen, LG webOS, Roku or recent Fire TV OS.

## 1. Unlock Developer options

Open Settings (the gear icon, or the gear button on the remote) and go to the "About" screen. Its place depends on the TV:

| Your TV | Where "About" is |
|---|---|
| Android TV (TCL, Hitachi, Philips, Sony, Xiaomi, Sharp, Nvidia Shield...) | Settings > Device Preferences > About |
| Google TV (newer Sony, TCL, Hisense, Chromecast with Google TV, Onn...) | Settings > System > About |
| Older Sony Bravia | Settings > Device Preferences > About (or Settings > About) |
| Xiaomi Mi Box / Mi TV with PatchWall | Settings > Device Preferences > About |

On that screen, highlight **Build** (on Google TV: **Android TV OS build**) and press **OK seven times**. A message
counts down and then says "You are now a developer!". If the TV asks for a PIN, it is the TV's parental-control
or account PIN.

## 2. Switch on USB debugging

Go back one screen. **Developer options** is now listed there (Device Preferences on Android TV, System on Google TV).
Open it and switch on **USB debugging**. If you also see **Network debugging** or **ADB debugging**, switch that on
too. Despite the name, this works over Wi-Fi: no cable needed.

## 3. Find the TV's IP address

The agent can usually find it on its own. To check by hand: Settings > Network & Internet > your Wi-Fi network; the IP
address is near the bottom, for example `192.168.x.x`. Make sure the computer is on the same Wi-Fi network: some
routers keep their 2.4 GHz and 5 GHz networks apart.

## 4. Accept the computer

When the agent connects, the TV shows "Allow USB debugging?". Tick **"Always allow from this computer"**, then press
**Allow**. A plain Allow only lasts one connection, and the prompt would keep coming back.

## If port 5555 stays closed

On some Google TV 12+ models, in Developer options open **Wireless debugging**, switch it on, choose **Pair device
with pairing code**, and tell the agent the code and the two port numbers shown. Wireless debugging switches itself off
whenever the TV's Wi-Fi drops.

## When you are done

Developer options: switch **USB debugging** (and Network or Wireless debugging) **off**, and optionally "Revoke USB
debugging authorisations". The agent will remind you: while debugging is on, anyone on your Wi-Fi network could connect
to the TV.
