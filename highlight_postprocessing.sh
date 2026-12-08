#!/usr/bin/env bash
###########################################################################
# Quake3_DemoHelpers - https://github.com/froschgrosch/Quake3_DemoHelpers #
# Licensed under GNU GPLv3. - File: highlight_postprocessing.sh           #
###########################################################################

## FUNCTIONS ##

function get_demo_data(){
    file_b=$(basename $file)
    echo "$file_b"

    udtoutput=$(zz_tools/UDT_json -a=g -c "$file")
    if [[ $? -ne 0 ]]
    then
        echo "Return code of UDT_json is $?! Moving to ./postprocessing/${demoType}_invalid/..."; echo

        mv "$file" "./postprocessing/${demoType}_invalid/"
        return 1
    fi

    # unfortunately, UDT_json does not exit with error code 1 when the demo is invalid.
    # this statement checks if there is exactly one gamestate, and if there are players and configstrings in the demo
    if [[ $(echo $udtoutput | jq '(.gameStates[].players | length == 0) or (.gameStates | length != 1) or (.gameStates[].configStringValues | length == 0)') == true ]]
    then
        echo 'Something is wrong with this demo file (Not exactly one gamestate, or no players or configStrings).'
        echo; echo "UDT_json output of $file:"

        echo "$udtoutput" | jq .
        echo "Moving to ./postprocessing/${demoType}_invalid/..."; echo

        mv "$file" "./postprocessing/${demoType}_invalid/"
        return 2
    fi

    # check if fs_game is valid
    gamename=$(echo "$udtoutput" | jq -r .gameStates[0].configStringValues.gamename)

    if [[ ! " ${allowedGames[*]} " =~ [[:space:]]${gamename}[[:space:]] ]]
    then
        echo "fs_game of demo is not valid ($gamename)!"; echo

        mv "$file" "./postprocessing/${demoType}_invalid/"
        return 3
    fi


    # demo seems ok, start extracting more data

    # get player (canonical name)
    player=$(echo "$udtoutput" | jq -r .gameStates[0].demoTakerCleanName)
    player=$(jq -r --arg name "$player" '( .[] | select(.names | index($name) != null) | .names[0] ) // ($name | sub("^LPG "; ""))' ./zz_config/players.json)

    # get year
    year=${file_b:0:4}

    # compute output path
    outputPath=$(jq -er --arg gamename "$gamename" --arg player "$player" --arg year "$year" --arg demoType "$demoType" '.outputPath[$gamename][$demoType] | gsub("\\{0\\}"; $player) | gsub("\\{1\\}"; $year)' ./zz_config/postprocessing/settings.json) || return 4

    return 0
}


## INITIALIZATION ##

# check if there are files in the input folders
ls ./highlight/output_*/*.dm_68 1> /dev/null 2>&1
if [ $? -eq 2 ]
then
    echo 'Error: No valid files in input folder!'
    exit 1
fi

# check if all external dependencies are available
jq --version 1> /dev/null 2>&1
if [ $? -ne 0 ]; then
    echo 'Error: jq is not available! Please refer to README.md.'
    exit 1
fi

if [ ! -x ./zz_tools/UDT_json ]; then
    echo 'Error: UDT_json is not available at the expected path! Please refer to README.md.'
    exit 1
fi

# check if there are any allowed mods
readarray -t allowedGames < <(jq -r '.outputPath | keys[]' ./zz_config/postprocessing/settings.json 2> /dev/null)

if [[ ${#allowedGames[@]} -eq '0' ]]
then
    echo 'Error: No mods specified in the config file.'; echo 'Please specify at least one valid mod in the config file.'
    exit 1
fi

# TODO: check if the mods are installed properly
# TODO: check if output folders exist and are writable?


## PROGRAM START ##

demoType="demo"
echo "Moving ${demoType}s..."
for file in ./highlight/output_${demoType}/*.dm_68; do
    get_demo_data || continue


    echo "Year: $year"
    echo "fs_game: $gamename"
    echo "Player: $player"
    echo
done


echo; echo 'Moving clips...'
for file in ./highlight/output_clip/*.dm_68; do
    file_b=$(basename -a $file)
    echo "$file_b"

    get_demo_data
    if [[ $? -ne 0 ]]; then
        continue
    fi

    echo "Year: $year"
    echo "fs_game: $gamename"
    echo "Player: $player"
    echo
done

echo; echo 'Post-processing is finished.'
