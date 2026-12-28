# ASCEND co-op • Raspberry Pi 5

One Godot 4.8 process on the Pi runs one private party of 1–4 players. The first player to create the room becomes lobby leader. No Windows machine hosts simulation. Use matching builds on every device. The shipped configuration binds only to loopback until you choose an interface.

## Update a running Raspberry Pi server

Use the same normal Linux account that owns the existing installation. This update assumes the existing server directory is `$HOME/ascend`. It keeps the installed server.cfg, Tailscale IP, UDP port, launcher and systemd service. No network changes are required.

1. Finish your current game. Copy **ascend.arm64**, **ascend.pck**, **SHA256SUMS**, **update.sh** and **UPDATE.md** together into a **separate** folder `$HOME/ascend-update` on the Pi. Keep the two matching build files together. Do not copy over the running folder.
2. If using the manual launcher, stop it with `~/ascend/stop.sh`. If using the active user service, leave it running for the updater.
3. In a Pi terminal run

```sh
cd "$HOME/ascend-update"
sh ./update.sh
```

The updater checks the hashes and runs the new release with `--verify-server` without binding a network port. Expect Intro, Office, Hospital, Laboratory, Quarantine and Machine Sector to be checked with two actors and zero cameras. If the check fails, keep the old files. On success the updater stops the active user service, checks the launcher lock, saves the previous binary and PCK together under the home directory and replaces only those two files. An active user service restarts automatically.

4. For manual startup run `~/ascend/start.sh`. For the service use `journalctl --user -u ascend.service -f` to read logs. Check for the same Tailscale address and UDP port as before. After joining, expect a ready entry for every peer followed by "Simulation running on floor 0" and later floors 1, 2 and 3.
5. Use matching Windows clients. Close the game first. Keep the old build in a separate directory. When using an existing Godot 4.8 standard Windows release client, replace its companion ASCEND.pck with the new Windows ASCEND.pck. The Pi's ascend.pck is a different file. Players using the editor should use the updated project. Reconnect using the same address.

For rollback, stop the game service with `systemctl --user stop ascend.service` or stop the manual process with `~/ascend/stop.sh`. Copy the previous ascend.arm64 and ascend.pck from the backup folder printed by the updater to `~/ascend/`, run `chmod 750 ~/ascend/ascend.arm64` and start the same way as before.


## Build on Windows

1. Restore the [local art dependencies](../levels/CREDITS.md) before making client builds from a fresh checkout. Open final_acend/project.godot in Godot 4.8 stable. Wait for imports. In Editor → Manage Export Templates install the **matching 4.8 stable standard** templates from Godot. A different minor version is insufficient. Verify the Linux ARM64 release template is installed. No editor or templates are needed on the Pi.
2. Open Project → Export. Use **Pi 5 Server** (Linux, arm64, dedicated server) and **Windows Client** (Windows Desktop, x86_64). Export release builds. Alternatively run in PowerShell from the final_acend folder, adjusting the executable path if needed.

```powershell
$godot = "$HOME\Desktop\Godot_v4.8-stable_win64.exe"
New-Item -ItemType Directory -Force ../ASCEND-build/pi,../ASCEND-build/windows
& $godot --headless --export-release "Pi 5 Server" ../ASCEND-build/pi/ascend.arm64
if ($LASTEXITCODE -ne 0) { throw "Server export failed" }
& $godot --headless --export-release "Windows Client" ../ASCEND-build/windows/ASCEND.exe
if ($LASTEXITCODE -ne 0) { throw "Client export failed" }
Copy-Item deploy/start.sh,deploy/stop.sh,deploy/ascend.service,deploy/server.cfg,deploy/update.sh ../ASCEND-build/pi/
$checks = foreach ($file in "ascend.arm64","ascend.pck") { (Get-FileHash "../ASCEND-build/pi/$file").Hash.ToLowerInvariant() + "  " + $file }
[IO.File]::WriteAllText("$PWD/../ASCEND-build/pi/SHA256SUMS",($checks -join "`n")+"`n",[Text.UTF8Encoding]::new($false))
Copy-Item levels/CREDITS.md ../ASCEND-build/windows/
$guide = [IO.File]::ReadAllText("$PWD/deploy/README.md")
[IO.File]::WriteAllText("$PWD/../ASCEND-build/pi/UPDATE.md",$guide.Substring($guide.IndexOf("## Update"),$guide.IndexOf("## Build on Windows")-$guide.IndexOf("## Update")))
Get-ChildItem ../ASCEND-build/pi,../ASCEND-build/windows
```

3. Verify both ascend.arm64 and ascend.pck exist before copying. The PCK alone is data. Keep the executable beside it. Transfer the **contents** of ../ASCEND-build/pi to a folder named ascend under the Pi user's home directory using a USB drive or private LAN file transfer. Keep the Linux shell scripts in LF format. Copy the full ../ASCEND-build/windows folder to both PCs including the PCK and any runtime DLLs. Do not mix PCKs or put build output in Git.

## Pi installation

Use Raspberry Pi OS **64-bit** with desktop. Run commands as the normal desktop user in Terminal. Use Ethernet when possible. The desktop can stay running.

```sh
uname -m
dpkg --print-architecture
sudo apt update
sudo apt install -y util-linux file
cd "$HOME/ascend"
sed -i 's/\r$//' start.sh stop.sh
chmod 750 ascend.arm64 start.sh stop.sh
file ascend.arm64
ldd ./ascend.arm64
ip -br -4 addr
nano server.cfg
```

Expect aarch64, arm64 and an ARM aarch64 ELF executable. Resolve any missing libraries reported by ldd before starting. If the file is x86-64, export again using the Pi preset. Use a reserved LAN IPv4 or the Pi's private VPN IPv4 for bind. Bind to a real address on the Pi, never the router's public IP. Example for a Pi whose LAN interface has this address

```ini
[server]
bind="192.168.1.50"
port=7000
players=4
```

Restart after changing settings. Use a single instance. With no configuration argument the server listens on 127.0.0.1 UDP 7000. From the project, a developer can instead run Godot with `--headless --audio-driver Dummy -- --server --config deploy/server.cfg`.

### Manual operation

```sh
cd "$HOME/ascend"
./start.sh
```

In a second terminal, check the socket and process. For background operation use the service below or `nohup ./start.sh >>server.log 2>&1 &` and `tail -f server.log`. Stop a manual instance with `./stop.sh`. This ends the session. Progress is in memory only.

```sh
cd "$HOME/ascend"
ss -lunp | grep ':7000'
ps -p "$(cat server.pid)" -o pid,etime,%cpu,rss,cmd
free -h
vcgencmd measure_temp
vcgencmd get_throttled
```

Connection, departure, floor and action logs use UTC and peer IDs. Lobby codes are not logged. Every 30 seconds Godot reports FPS, physics frame time and engine allocations. Check OS RSS separately in KiB. At 60 physics ticks per second the simulation has about 16.7 ms per tick. Check sustained performance with four players and the active hunter, watch for swapping and throttling, and use adequate cooling.

### Optional automatic startup

Stop any manual instance first. Install as a per-user service, without running Godot as root. The optional linger setting permits startup before desktop login. If the VPN or network address is late, systemd retries a failed bind.

```sh
mkdir -p "$HOME/.config/systemd/user"
cp "$HOME/ascend/ascend.service" "$HOME/.config/systemd/user/"
systemctl --user daemon-reload
systemctl --user enable --now ascend.service
sudo loginctl enable-linger "$USER"
systemctl --user status ascend.service
journalctl --user -u ascend.service -f
```

Use `systemctl --user stop ascend.service`, `systemctl --user restart ascend.service` or `systemctl --user disable --now ascend.service` as appropriate. Stop before updating both executable and PCK. Preserve the Pi's local server.cfg.

## Network access

**Prefer a private VPN for friends.** ENet traffic in this build is unencrypted. Codes control joining, with no account authentication. Anyone with network access can claim an empty server first. Restrict access to trusted devices. Do not share codes publicly. No UPnP, router or firewall changes are performed by the game.

### Private fallback for CGNAT, DS-Lite or restrictive routers

1. Follow the [Tailscale quickstart](https://tailscale.com/kb/1017/install) on the Pi and both Windows PCs. Use individual accounts and device sharing or a private tailnet. Approve only the intended machines and restrict grants to these players reaching the Pi on UDP 7000. Review existing broad grants as permissions are additive.
2. Run `tailscale ip -4` on the Pi. Use that address in server.cfg and on both PCs. Restart ASCEND. Use `tailscale status` and `tailscale ping PI_ADDRESS` to check reachability. No public game or SSH port forwarding is required.
3. If an active UFW policy blocks the game, use a scoped allow rule for each PC's VPN address, for example `sudo ufw allow in on tailscale0 from 100.101.102.103 to any port 7000 proto udp`. Replace the example address. Check the VPN access policy too. VPN addresses in 100.64/10 are normal and are separate from the ISP WAN address.

### LAN and optional direct internet

1. First test on the LAN using the Pi's reserved LAN IP. Inspect the active firewall with `sudo nft list ruleset` and, if installed, `sudo ufw status verbose`. Use your existing firewall manager. If UFW is active, an example for one trusted LAN PC is `sudo ufw allow in on eth0 from 192.168.1.60 to any port 7000 proto udp`. Replace interface and source IP as appropriate. For remote friends substitute each friend's public IPv4 as the source if their address is stable. Keep other inbound traffic restricted. If using another firewall apply the equivalent source, interface and UDP destination restriction. Do not turn off protections, flush rules or enable a new firewall blindly. Review UFW rules with `sudo ufw status numbered` and remove obsolete exceptions using `sudo ufw delete NUMBER`.
2. Check the internet/WAN status in the home router. Compare its IPv4 with `curl -4 https://icanhazip.com` on a device on that connection with any exit VPN off (this contacts an external IP-check service). A differing address suggests upstream NAT. A WAN in 100.64.0.0–100.127.255.255, 10/8, 172.16–31/12 or 192.168/16 is not a public IPv4. Check for a second router, ISP CGNAT, DS-Lite or AFTR status, or no native public IPv4. Ask the ISP for a reachable public IPv4 or use the VPN. A matching address still does not guarantee inbound access.
3. Only if you choose direct access and have public IPv4, reserve the Pi's DHCP lease. Forward **UDP only**, external 7000 to the Pi LAN IP internal 7000. Match the configured port if changed. Restrict sources on the router as well where supported. No TCP, SSH, router administration, DMZ or other ports are required. If source filtering is unavailable, prefer VPN. Remove the mapping when finished.
4. Test with a real client on another network, for example a mobile hotspot, using the public IPv4. LAN players use the LAN address even when NAT loopback is unavailable. Check server logs for the connection. A TCP port checker cannot validate ENet. Keep Windows Firewall enabled. Allow ASCEND outbound UDP to the chosen server if local policy requires it. Windows clients do not need inbound port forwarding.

## Play

Launch ASCEND.exe on each PC or use F5 in the editor. Choose Singleplayer for the normal offline loading sequence. For co-op

1. Select Multiplayer, enter the same reachable server IP and port on each PC and choose Connect to Server. Enter player names. Join or create within 60 seconds of connecting.
2. One player selects Create Private Lobby and privately shares the 10-character code. Others enter it and select Join Private Lobby. Everyone selects Ready, including the leader. The leader selects Start game. A solo player can start alone. The server closes admissions during a run. Previously connected players can reconnect with Resume session on the same running client while at least one teammate remains connected.
3. E collects an item or operates a control. F uses your collected flashlight. Each physical pickup is exclusive. The city has one light per player. Each player can take one. Unclaimed lights are available on arrival. Enter the lift together and leave it together after arrival. Fuses are shared, so any teammate can insert them. Restore all three circuits and return together. Being caught ends the run for everyone.
4. R votes to restart the current floor after death or completion. All remaining players vote. F10 disconnects during play. Escape releases the mouse and clicking recaptures it. Disconnecting removes that player from the elevator and voting requirements. Shared fuses remain. Personal lights leave with their owner. The last departure clears the lobby. The office lift takes everyone to hospital admissions. Hold Tab to review patient tags or lab reports. Use E on the keypad buttons or console. The laboratory exit leads to Quarantine. Open and enter lockers with E. Use Space to cycle surveillance feeds and E to return. Clear Machine Sector to reach the temporary ending.

## Regression and extension

For repeatable Windows loopback tests use a free UDP 7000 with one server and two client processes. From the project root first remove only the previous test rendezvous file `.godot/coop-pin` if present. Run each line in a separate terminal with Godot 4.8 on PATH. The test scripts use synthetic control actions and the ordinary RPC surface. Keep their game windows running. Repeat with the word death appended on both client lines to test capture and restart.

```text
godot --headless -- --server
godot --audio-driver Dummy --script tools/check_coop.gd -- host
godot --audio-driver Dummy --script tools/check_coop.gd -- guest
```

The server should report zero cameras. Each client should report one. Check the host log for campaign completion, restart and one remaining actor. Run offline regressions with `godot --fixed-fps 60 --script tools/check_elevator.gd -- --flashlight`, `godot --fixed-fps 60 --script tools/check_office.gd` and `godot --headless --script tools/check_player.gd`. Also run `godot --headless --script tools/check_sectors.gd` and `godot --headless --script tools/check_encounters.gd` for the upper floors. Run `godot --headless --script tools/check_supply.gd -- --server` to check party sizes and ownership. Append `resume death` to both test client lines to exercise a reconnect followed by capture and a restart.

The server simulates at 60 Hz. Clients send bounded movement at 30 Hz and receive interpolated 20 Hz snapshots. E, F, jump and floor changes use reliable messages. The server resolves interactions using its own raycast and sends accepted actions to clients. Movement follows server positions, so high round-trip latency will be perceptible. Movement has no client prediction. Resume tickets are session only and disappear when the client closes.

To add a floor register its scene in FLOORS in shared/coop/session.gd and the Pi preset. Reuse Player, Elevator with Arrival, Interaction children and the office_door group. The shared round handles actor spawning, inputs, items, transitions and checkpoints. Use the floor's coop_round property for custom objective hooks. Gate any new AI or world-changing physics to the server and replicate any new autonomous state in shared/coop/round.gd. Configure the previous floor's completion to release the lift. The campaign currently ends with the temporary completion screen in Level 05.

References: [Godot dedicated exports](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_dedicated_servers.html), [Godot ENet](https://docs.godotengine.org/en/stable/tutorials/networking/high_level_multiplayer.html), [firewall examples](https://documentation.ubuntu.com/server/how-to/security/firewalls/), [shared IPv4 ranges](https://www.rfc-editor.org/rfc/rfc6598), [DS-Lite](https://www.rfc-editor.org/rfc/rfc6333).
