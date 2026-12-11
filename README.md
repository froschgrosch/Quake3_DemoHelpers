# Quake3_DemoHelpers

A collection of tools to make the task of sorting demos and highlight clips easier. 

The `extract_serverdemo.ps1` script uses a very slightly modified version of Chomenor's [server side recording implementation](https://github.com/Chomenor/Quake3e/tree/server_side_recording) which ignores missing pak0-pak8 files. However, the scripts are independent of each other so it is not mandatory to install that binary if you do not intend to use that particular tool.

It IS however required to install UDT_cutter and UDT_json to ensure functionality of all scripts. The aforementioned tools can be obtained at [myT's page](https://myt.playmorepromode.com/udt/redirections/), check *windows_console_x64*,  *windows_console_x86*, *linux_console_x64* or *linux_console_x86*. The bash scripts also require the [jq](https://jqlang.org/) utility to be installed (e.g. `sudo apt install jq` for debian-based systems).

The script for extracting demos from server-side demos is currently only available in powershell.

## Basic Workflow (Quick Start)

All external dependencies for the scripts that you intend to use need to be installed before demo processing can start.
It is also required to create the folder structure as detailed in the file and folder structure section (e.g. highlight, serverdemo, rename, postprocessing etc...).
Take a look at the supplied configuration files and check what needs to be changed to fit your requirements.

The bash scripts for renaming and post-processing can be invoked with the command line option `-d` or `--dry-run`. When the scripts are invoked with dry-run mode enabled, the input files will stay in place, and no new folders will be created. This is useful for testing purposes (e.g. checking if the new filenames are correct, or checking if the post-processing folders are configured correctly).

After successful installation, it is possible to bulk process various types of demos as follows:

### Starting from a server-side recorded demo (powershell-only)

When you have recorded server-side demos, the script expects you to copy the whole folder structure from the server-side `records` folder, e.g. `records/2025-04-21/20-30-58-ra3map1.rec` so that the parent `2025-04-21` folder sits inside the local input folder.

1. Put serverdemo folders in `serverdemo/input/`.
2. Invoke `extract_serverdemo.ps1`.
3. Examine output files and choose what to keep.
4. Put freshly extracted demos into `extract_highlight/input` and continue at section *Extracting highlights*.

### Starting from Quake3e/OSP-style named demos

1. Put demo files in `rename/input/`.
2. Invoke `rename.ps1` or `rename.sh`.
3. Put freshly renamed demos into `extract_highlight/input` and continue at section *Extracting highlights*.

*The following naming styles are currently supported:*

| **Naming style**                                                 | **Recorded by**                         |
|------------------------------------------------------------------|-----------------------------------------|
| `{datecode (14 digits)}-{server address OR localhost}-{mapname}` | quake3e (`cl_autoRecordDemo 1`)         |
| `{playername + gamemode + mapname}-year.month.day-hour.min.sec`  | OSP (`cg_autoAction`, consult OSP docs) |

### Extracting highlights from renamed/extracted demos

1. Verify that the correct files are in the input folder `extract_highlight/input`.
2. Invoke `extract_highlight.ps1` or `extract_highlight.sh`.
3. Your existing Quake 3 instance will launch and play back the current clip automatically. Look at each extracted clip and decide what to do.
4. The processed files can be found in `extract_highlight/output_clip` and `extract_highlight/output_demo`, respectively.
5. *(Optional)*: Continue at section *Auto-move demos*.

### Auto-move demos to archival folder

After configuring the output paths *(see section postprocessing\settings.json)* this script will move all demo and clip files to the correct folder, while continuing at the last valid clip number.

1. Invoke `highlight_postprocessing.ps1` or `highlight_postprocessing.sh`.
2. The clips and demos will be moved to their respective output folders.
3. Any invalid files will be put in the `postprocessing/` folder to be retrieved by the user.

## File and folder structure

```text
|---baseq3/
|   |
|   |---default.cfg
|   |---q3config_server.cfg
|
|---highlight/
|   |
|   |---temp/
|   |---input/
|   |---output_clip/
|   |---output_demo/
|
|---postprocessing/
|   |
|   |---clip_invalid/
|   |---demo_invalid/
|
|---rename/
|   |
|   |---input/
|   |---output/
|   
|---serverdemo/ (powershell-only)
|   |
|   |---input/
|   |    |
|   |    |---yyyy-mm-dd/
|   |        |
|   |        |---hh-mm-ss-map.rec
|   |            ...
|   |
|   |---output/
|
|---zz_config/
|   |
|   |---highlights/
|   |   |
|   |   |---q3cfg/
|   |   |   |
|   |   |   |---arena.cfg
|   |   |       ...
|   |   |
|   |   |---settings.json
|   |
|   |---players.json
|
|---zz_tools/
|   |
|   |---UDT_cutter(.exe)
|   |---UDT_json(.exe)
|
|---extract_highlight.ps1
|---extract_serverdemo.ps1
|---rename.ps1
|---highlight_postprocessing.ps1
|
|---extract_highlight.sh
|---rename.sh
|
|---quake3e.ded.x64.exe
```

## Configuration

### Global configuration

#### `players.json`

This file contains all players and their respective aliases and chat binds.

The first player name is their "canonical" name. All occurences of the "alias" names (all other ones) will be replaced by this in the processing scripts.

*Example player object:*

```JSON
{ 
    "names": [ "froschgrosch", "LPG froschgrosch", "LPG froschgro" ],
    "demoMarkers": [ "burt, please mArKdEmO", "y" ]
}
```

### Post-Processing

The postprocessing script moves all demo and clip files to their defined output folders automatically. Clip numbers are handled based on what is already present in the target folder.
New folders are created automatically for each new year. 

If there is no output folder defined for the fs_game of a particular demo, it is moved to the respective "invalid" folder where it can be retrieved afterwards.

#### `postprocessing\settings.json`

Here the different output folders are defined. `{0}` will be substituted with the player name, `{1}` will be replaced by the year.
The path must not contain a trailing slash or backslash.

*Example fs_game object for Windows (note the double backslash):*

```JSON
"arena": {
    "demo": "C:\\path\\to\\RA3_demoFolder\\{0}\\{1}",
    "clip": "C:\\path\\to\\RA3_clipFolder\\{0}\\{1}"
}
```

*Example fs_game object for Linux:*

```JSON
"arena": {
    "demo": "/home/user/path/to/RA3_demoFolder/{0}/{1}",
    "clip": "/home/user/path/to/RA3_clipFolder/{0}/{1}"
}
```

### Highlights

#### `highlights\settings.json`

| **Setting**      | **Explanation**                                                                                                                                    |
|------------------|----------------------------------------------------------------------------------------------------------------------------------------------------|
| `defaultOffset`  | This setting defines the default clip offset (the time from when the clip starts/ends until when the clip event actually happens)                  |
| `q3install.*`    | In this setting the quake3 install path, binary name and allowed mods are defined.                                                                 |
| `configSwapping` | This setting decides if config swapping is enabled or not.                                                                                         |
| `pauseAtStart`   | This setting makes the program pause before starting execution. Useful for moving the window to a different screen before starting the extraction. | 

#### Config swapping

An optional feature of `extract_highlight` is the config file swapping. This feature allows the user to have separate config files for viewing demo of multiple mods. Those config files will be swapped in dynamically while the script runs.

For each mod there should be a q3config file named appropiately, for example `arena.cfg` or `osp.cfg` in the *q3cfg* folder. Only files for mods contained in `q3install.allowedGames` will be considered.

## Suggested settings for viewing demos

```text
// Binds
bind 1 "toggle timescale 1 0; timescale"
bind 2 "toggle timescale 2 0; timescale"
bind 3 "toggle timescale 5 0; timescale"
bind 4 "toggle timescale 10 0; timescale"
bind 5 "toggle timescale .5 0; timescale"
bind 6 "toggle timescale .25 0; timescale"
bind 7 "toggle timescale .1 0; timescale"
bind 8 "timescale 0; echo Playback paused."
bind b "timescale 1; demo highlight_preview; echo Playback restarted."
bind c "quit"
bind v "toggle s_volume 0 0.1; s_volume"
bind s "toggle r_fastsky"

// Settings
seta s_musicvolume "0"
seta s_volume "0"
seta r_picmip "0"
seta r_fastsky "1"
seta cg_simpleItems "1"
seta cg_draw3dIcons "1"

// for RA3 (arena) only
seta cg_enemyColor "00FFFF:00FFFF:00FF00"
seta cg_enemyModel "tankjr/default"

// for OSP only
seta cg_enemyColors "2662"
seta cg_enemyModel "tankjr/pm"
```
