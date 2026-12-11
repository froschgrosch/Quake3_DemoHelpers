#!/usr/bin/env bash
###########################################################################
# Quake3_DemoHelpers - https://github.com/froschgrosch/Quake3_DemoHelpers #
# Licensed under GNU GPLv3. - File: highlight_postprocessing.sh           #
###########################################################################

# Options:
# --dry-run or -d: calculate new indexes, but don't move files and don't create new directories

## FUNCTIONS ##

function get_demo_data(){
    file_b=$(basename $file)
    echo "$file_b"

    udtoutput=$(zz_tools/UDT_json -a=g -c "$file")
    if [[ $? -ne 0 ]]
    then
        echo "Return code of UDT_json is $?! Moving to ./postprocessing/${demoType}_invalid/..."; echo

        [[ $1 != '-d' && $1 != '--dry-run' ]] && mv "$file" "./postprocessing/${demoType}_invalid/"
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

        [[ $1 != '-d' && $1 != '--dry-run' ]] && mv "$file" "./postprocessing/${demoType}_invalid/"
        return 2
    fi

    # check if fs_game is valid
    gamename=$(echo "$udtoutput" | jq -r .gameStates[0].configStringValues.gamename)

    if [[ ! " ${allowedGames[*]} " =~ [[:space:]]${gamename}[[:space:]] ]]
    then
        echo "fs_game of demo is not valid ($gamename)!"; echo

        [[ $1 != '-d' && $1 != '--dry-run' ]] && mv "$file" "./postprocessing/${demoType}_invalid/"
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

# display dry-run warning message
if [[ $1 == '-d' || $1 == '--dry-run' ]]; then
    echo "Warning: This script has been invoked with argument \"$1\" and will be running in dry-run mode."
    echo "No files will be moved, and no new directories will be created."; echo
elif [[ $1 != '' ]]; then
    echo "Error: Unknown command line argument \"$1\"!"
    exit 1
fi

# check if there are any allowed mods
readarray -t allowedGames < <(jq -r '.outputPath | keys[]' ./zz_config/postprocessing/settings.json 2> /dev/null)

if [[ ${#allowedGames[@]} -eq '0' ]]
then
    echo 'Error: No mods specified in the config file.'; echo 'Please specify at least one valid mod in the config file.'
    exit 1
fi

echo "Checking if output folders exist and are valid and writable..."
readarray -t pathCheck < <(jq -r '.outputPath[][]' ./zz_config/postprocessing/settings.json 2> /dev/null)

for path in "${pathCheck[@]}"; do
    echo "Checking \"$path\"..."

    if [[ $path != *'{0}'* || $path != *'{1}'* ]]; then
       echo "Error: Output path \"$path\" does not contain both {0} and {1}!"; echo "Please check your post-processing output paths!"
       exit 1
    fi

    # check last character
    if [[ ${path#${path%?}} == '/' ]]; then
       echo "Error: Output path \"$path\" has a trailing slash!"; echo "Please check your post-processing output paths!"
       exit 1
    fi

    # This section removes directories from the back to the front, until no {0} and {1} is left. A run of this algorithm could look like this:
    # /home/user/test/clip/{0}/{1}
    # /home/user/test/clip/{0}/
    # /home/user/test/clip/
    # The last remaining directory is then checked for writability.

    truncPath="$path"

    # remove {0} and {1}
    while [[ $truncPath  == *'{0}'* || $truncPath == *'{1}'* ]]; do

       # check if there is still something left to remove
        if [[ $truncPath != */* || -z $truncPath ]]; then
            echo 'Error: Output path truncation was not successful. Path is empty after truncation!'
            echo "Please check your post-processing output paths!"
            echo "Original path: $path"
            exit 1
        fi

        # truncate path
        truncPath=${truncPath%/*}
        #echo "$truncPath"
    done

    if [[ ! -w $truncPath ]]; then
        echo "Error: Output path \"$truncPath\" is not writable!"
        exit 1
    fi
done
echo

## PROGRAM START ##

demoType="demo"
echo "Moving ${demoType}s..."
for file in ./highlight/output_${demoType}/*.dm_68; do
    get_demo_data || continue

    # create output folder if it does not yet exist
    [[ $1 != '-d' && $1 != '--dry-run' ]] && [[ -d "$outputPath/" ]] || mkdir -p -- "$outputPath/"

    #[[ $1 != '-d' && $1 != '--dry-run' ]] && cp --preserve=timestamps -- "$file" "$outputPath/"
    [[ $1 != '-d' && $1 != '--dry-run' ]] && mv -- "$file" "$outputPath/"
done


# create array for clip indexes
declare -A clipIndex=()

demoType="clip"
echo; echo "Moving ${demoType}s..."
for file in ./highlight/output_${demoType}/*.dm_68; do
    get_demo_data || continue

    # check if the clip index is already set, get it otherwise
    if [[ ! -v clipIndex["$outputPath"] ]]
    then
        if [[ -d "$outputPath/" ]] # output directory exists, check for files
        then
            clipnum=$(ls -1 "$outputPath"/*.dm_68 2>/dev/null | tail -n 1 2>/dev/null | xargs -- basename 2>/dev/null)
            # todo: filter valid files, this is quite a crude way to go about things...

            if [[ ${PIPESTATUS[0]} -ne 0 ]] # no clips found
            then
                clipIndex["$outputPath"]=0
            else
                # get clip number
                clipnum=${clipnum:0:4}

                # assign current next number
                clipIndex["$outputPath"]=$(( 10#$clipnum + 1 ))
            fi
        else
            # output directory does not exist, create it
            [[ $1 != '-d' && $1 != '--dry-run' ]] && mkdir -p -- "$outputPath/"
            clipIndex["$outputPath"]=0
        fi

        #echo "new index: ${clipIndex["$outputPath"]}"
    fi

    printf -v newName -- '%04d_%s' "${clipIndex["$outputPath"]}" "$file_b"
    clipIndex["$outputPath"]=$(( clipIndex["$outputPath"] + 1 ))

    printf -- 'Game: "%s" - New index: %04d - Moving %s...\n\n' "$gamename" "${clipIndex["$outputPath"]}" "$file_b"

    #[[ $1 != '-d' && $1 != '--dry-run' ]] && cp --preserve=timestamps -- "$file" "$outputPath/$newName"
    [[ $1 != '-d' && $1 != '--dry-run' ]] && mv -- "$file" "$outputPath/$newName"
done

echo 'Post-processing is finished.'
