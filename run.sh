#!/usr/bin/bash

###############################################################################
# @bash script: ./run.sh 
# @description: Run script to make things easier.
#
# @last-modified: 2026-12-16
###############################################################################

# COLORS
RED='\033[1;31m'
CYAN="\033[0;36m"
GREEN='\033[1;32m'
YELLOW='\033[1;33m'
LIGHTPURP='\033[1;35m'
NC="\033[0m"

# PROJECT VARIABLES
PROJECT="ToonTanks"
# used so commands work on machines with podman and docker installed without having to modify script.
if command -v docker >/dev/null 2>&1; then
    CONTAINER_ENGINE="docker"
elif command -v podman >/dev/null 2>&1; then
    CONTAINER_ENGINE="podman"
fi


# =============================================================================
# Generate files for unreal project code.
# =============================================================================
function generate_project_files()
{
  "${UNREAL_PATH}/Engine/Build/BatchFiles/Linux/GenerateProjectFiles.sh" "${PWD}/${PROJECT}.uproject"
}


# =============================================================================
# Compile unreal project code.
# =============================================================================
function compile_code()
{
  make "${PROJECT}Editor"
  
  RESULT=$?

  if [[ ${RESULT} -gt 0 ]]; then
      echo -e "|------------ ${RED}FAILED TO COMPILE APPLICATION SOURCE CODE${NC} ------------|"
      return 1
  else
      echo -e "|------------ ${GREEN}SUCCESSFUL COMPILE OF APPLICATION SOURCE CODE${NC} ------------|"
      return 0
  fi
}


# =============================================================================
# Run unreal project code in Editor.
# =============================================================================
function run_editor()
{
  "${UNREAL_PATH}/Engine/Binaries/Linux/UnrealEditor" "${PWD}/${PROJECT}.uproject"
}


# =============================================================================
# Handle Unreal unit and component tests.
# =============================================================================
function run_tests()
{
  # make sure code works.
  compile_code
  RESULT=$?
  if [[ RESULT -eq 1 ]]; then
    exit 1
  fi

  # Delete old test Result.
  if [[ -s "${PWD}/Saved/Testing/index.json" ]]; then
    rm ${PWD}/Saved/Testing/index.json
  fi

  # Set test flags for test to render on or off screen.
  RENDER_FLAGS="-RenderOffScreen"
  if [[ $3 == "EDITOR" ]]; then 
    RENDER_FLAGS=""
  fi
  if [[ $3 == "NOGPU" ]]; then 
    RENDER_FLAGS="-NullRHI"
  fi

  # flag to set whether running unit or functional tests.
  TEST_TYPE=""
  TEST_NAME="$2"
  TEST_STRING=""
  if [[ $1 == "--unit-test" || "$1" == "-u" ]]; then 
    FAILED_TEST_TYPE="fullTestPath"
    TEST_TYPE="UEUnitTests."
    TEST_STRING="UEUnitTests"
    RENDER_FLAGS="-NullRHI"
  fi
  if [[ $1 == "--func-test" || "$1" == "-f" ]]; then 
    FAILED_TEST_TYPE="testDisplayName"
    TEST_TYPE="Project.Functional Tests.Maps.TestLevel."
    TEST_STRING="UEFuncTests"
    if [[ $2 == "EDITOR" ]]; then
      TEST_NAME=""
      RENDER_FLAGS=""
    fi
  fi

  # Execute automation unit test.
  "${UNREAL_PATH}/Engine/Binaries/Linux/UnrealEditor" "${PWD}/${PROJECT}.uproject" \
    "/Game/Main" -NoSound -ExecCmds="Automation RunTests ${TEST_TYPE}${TEST_NAME}" -Unattended \
    "${RENDER_FLAGS}" -NoSplash -TestExit="Automation Test Queue Empty" \
    -ReportExportPath="${PWD}/Saved/Testing/" -log="unreal_unit_text.txt"

  # Parse output and log.
  if [[ -s "${PWD}/Saved/Testing/index.json" ]]; then
    echo -e "|---------------------------------------------------------------------------------------|"
    echo -e "  *** Unit Test Results for ${LIGHTPURP}${TEST_STRING}.${TEST_NAME}${NC} ***"
    echo -e "|---------------------------------------------------------------------------------------|"
    tput setaf 2
    grep '"succeeded"' ${PWD}/Saved/Testing/index.json | sed -r 's/^[^:]*:(.*),$/| --- Tests Succeeded:               \1/'
    tput setaf 3
    grep '"succeededWithWarnings"' ${PWD}/Saved/Testing/index.json | sed -r 's/^[^:]*:(.*),$/| --- Tests Succeeded with Warnings: \1/'
    tput setaf 1
    grep '"\failed\"' ${PWD}/Saved/Testing/index.json | sed -r 's/^[^:]*:(.*),$/| --- Tests Failed:                  \1/'
    tput sgr0

    FAILED=$(grep '"\failed\"' ${PWD}/Saved/Testing/index.json | sed -r 's/^[^:]*:(.*),$/\1/')

    grep '"\notRun\"' ${PWD}/Saved/Testing/index.json | sed -r 's/^[^:]*:(.*),$/| --- Tests Not Run:                 \1/'
    tput setaf 4
    grep '"\totalDuration\"' ${PWD}/Saved/Testing/index.json | sed -r 's/^[^:]*:(.*),$/| Execution Time: \1 seconds/'
    tput sgr0

    echo -e "|---------------------------------------------------------------------------------------|"

    # Print failures of tests.
    if [[ "${FAILED}" -gt "0" ]]; then
      FAILED=$(grep -B 2 -rn '"state": "Fail"' "${PWD}/Saved/Testing/index.json" | grep -E "${FAILED_TEST_TYPE}" | grep -o -P "(?<=${FAILED_TEST_TYPE}\": \").*(?=\",)")
      echo -e "${RED}- FAILED TESTS: \n${NC}${FAILED}"
    fi

    # Finish the output previous before the failure code above.
    echo -e "|---------------------------------------------------------------------------------------|"
  else
    echo -e "|---------------------- ${RED}ERROR${NC}: Unable to Run tests. ---------------------|" >&2
    exit 1
  fi
}


# =============================================================================
# Package project.
#
# Arguments:
#   $2 - Package Type (Development, Shipping, DebugGame)
# =============================================================================
function package_game()
{
  # Get the package type from args
  PACKAGE_TYPE="$2"
  if [[ "${PACKAGE_TYPE}" != "Development" && "${PACKAGE_TYPE}" != "Shipping"  && "${PACKAGE_TYPE}" != "DebugGame" ]]; then
    echo -e "${RED}ERROR:${NC} Invalid Args For!: $1" >&2
    echo "  - Valid Args include:"
    echo -e "    ./run.sh -p ${CYAN}Development${NC}" 
    echo -e "    ./run.sh -p ${CYAN}Shipping${NC}" 
    echo -e "    ./run.sh -p ${CYAN}DebugGame${NC}"  
    exit 1
  fi

  echo -e "|----------------------- ${YELLOW}Cooking project........${NC} -----------------------|" 

  # Package project command.
  "${UNREAL_PATH}/Engine/Build/BatchFiles/RunUAT.sh" -ScriptsForProject="${PWD}/${PROJECT}.uproject" Turnkey \
    -command=VerifySdk -platform=Linux -UpdateIfNeeded -EditorIO -EditorIOPort=39887 \
    -project="${PWD}/${PROJECT}.uproject" BuildCookRun -nop4 -utf8output -nocompileeditor \
    -skipbuildeditor -cook -project="${PWD}/${PROJECT}.uproject" -target="${PROJECT}"  \
    -unrealexe="${UNREAL_PATH}/Engine/Binaries/Linux/UnrealEditor" -platform="Linux" -installed \
    -stage -archive -package -build -pak -iostore -compressed -prereqs \
    -archivedirectory="${PWD}/" -clientconfig="${PACKAGE_TYPE}" -nocompile -nocompileuat 
  
  # Did cook pass or fail.
  RESULT=$?
  if [[ RESULT -eq 1 ]]; then
    echo -e "|------------------------ ${RED}Unable to Package Game.${NC} -----------------------|" >&2
    exit 1
  fi

  echo -e "${GREEN}Done Cooking........${NC}" 

  # Copy Configs.
  echo -e "Copying Config files........"
  STAGED_GAME_CONFIG="${PWD}/Saved/StagedBuilds/Linux/${PROJECT}/Config"
  mkdir -p "${STAGED_GAME_CONFIG}"
  # cp "${PWD}"/Config/*.json "${STAGED_GAME_CONFIG}"
  cp "${PWD}"/Config/*.ini "${STAGED_GAME_CONFIG}"

  echo -e "|-------------------------- ${GREEN}Done Copying Files ${NC} --------------------------|" 
  echo -e "|--------------------------- ${GREEN}Package Complete ${NC} ---------------------------|" 
}


# =============================================================================
# Run packaged game.
#
# Arguments:
#   $2 - Sets nullRhi option.
# =============================================================================
function run_game()
{
  GAME="${PWD}/Saved/StagedBuilds/Linux/${PROJECT}.sh"
  if [[ -f "${GAME}" ]]; then
    if [[ $2 == "NOGPU" ]]; then 
      "${GAME}" -nullRhi
    else
       "${GAME}"
    fi
  else
    echo -e "${RED}ERROR:${NC} \"${CYAN}${PROJECT}.sh${NC}\" does not exist" >&2
  fi
}


# =============================================================================
# Clean up unreal folders.
#
# Arguments:
#   $2 - tells whether to delete all binaries, or built artifacts.
# =============================================================================
function clean_resources()
{ 
  if [[ $2 == "untracked" ]]; then
    # remove folders that get rebuilt.
    rm -rf \
      $PWD/.vscode \
      $PWD/Binaries \
      $PWD/Build \
      $PWD/DerivedDataCache \
      $PWD/Intermediate \
      $PWD/Linux \
      $PWD/Saved

    echo "All untracked files removed!"
  # Clean all core files out of $UNREAL_ENGINE binaries.
  elif [[ $2 == "bin" ]]; then
    find "$UNREAL_ENGINE"/Engine/Binaries/Linux/ -type f -name "core.Unreal*" -delete

    echo "All *.core files in binaries removed!"
  # Clean all artifacts out of directory.
  elif [[ $2 == "" ]]; then
        rm -rf \
                "$PWD"/.vscode \
                "$PWD"/Binaries \
                "$PWD"/Build \
                "$PWD"/DerivedDataCache \
                "$PWD"/Intermediate \
                "$PWD"/Linux \
                "$PWD"/Saved

        echo "All build-artifacts folders removed!"
  # Incorrect input.
  else
      echo -e "${RED}ERROR:${NC} Invalid Args For!: $1" >&2
      echo "  - Valid Args include:"
      echo -e "     ./run.sh -x ${CYAN}untracked${NC}" 
      echo -e "     ./run.sh -x ${CYAN}bin${NC}"
      echo -e "     ./run.sh -x"
  fi
}


# =============================================================================
# Docker commands for headless globe and stop and clean containers and images.
#
# Arguments:
#   $2 - tells what docker command to run.
# =============================================================================
docker_cmds()
{
  TAG_NAME="unreal-test"

  # build headless-globe image.
  if [[ $2 == "build" ]]; then
    # build docker image.
    $CONTAINER_ENGINE build  \
        -f Docker/Dockerfile \
        -t "${TAG_NAME}" \
    .

  # run headless-globe container.
  elif [[ $2 == "run" ]]; then
    $CONTAINER_ENGINE run \
        --network=host \
        --detach \
    "${TAG_NAME}"

  # Kill and remove all running docker containers on machine.
  elif [[ $2 == "stop" ]]; then
    $CONTAINER_ENGINE rm -f $($CONTAINER_ENGINE ps -aq)

    echo "All docker containers removed!"
  # Remove all unused docker images on machine.
  elif [[ $2 == "remove" ]]; then
    $CONTAINER_ENGINE image prune --all --force

    echo "All docker images removed!"
  # Incorrect input.
  else
    echo -e "${RED}ERROR:${NC} Invalid Args For!: $1" >&2
    echo "  - Valid Args include:"
    echo -e "    ./run.sh -d ${CYAN}build${NC}"
    echo -e "    ./run.sh -d ${CYAN}run${NC}" 
    echo -e "    ./run.sh -d ${CYAN}stop${NC}"  
    echo -e "    ./run.sh -d ${CYAN}clean${NC}"
  fi
}


# =============================================================================
# MAIN
# =============================================================================
case "$1" in
    # Generate unreal project files.
    # Example: ./run.sh -g
    -g|--generate)
        generate_project_files
    ;;
    # Command to compile project code.
    # Example: ./run.sh -c
    -c|--compile)
        compile_code
    ;;
    # Command to launch editor with project.
    # Example: ./run.sh -e
    -e|--editor)
        run_editor
    ;;
    # Command to compile code and to launch editor with project.
    # Example: ./run.sh -m
    -m|--make)
        compile_code
        run_editor
    ;;
    # Command to kick off unit tests of your choosing. Run all tests with no testname provided
    # Example Run all:       ./run.sh -u
    # Example Single test:   ./run.sh -u Pawns.BasePawn.SpawnActor
    -u|--unit-test)
        run_tests "$@"
    ;;
    # Command to kick off funcitonal component tests of your choosing. Run all tests with no testname provided
    # Example Run all:     ./run.sh -f                          -- OR --  ./run.sh -f EDITOR
    # Example Single test: ./run.sh -f TT_functional_test_tank  -- OR --  ./run.sh -f TT_functional_test_tank EDITOR
    -f|--func-test)
        run_tests "$@"
    ;;
    # Command to package project code.
    # Example: ./run.sh -p Development -- OR -- ./run.sh -p DebugGame -- OR -- ./run.sh -p Shipping
    -p|--package)
        package_game "$@"
    ;;
    # Command to launch project packaged game.
    # Example: ./run.sh -r
    -r|--run)
        run_game "$@"
    ;;
    # Command to package project code and launch project packaged game.
    # Example: ./run.sh -b
    -b|--build)
        package_game "$@"
        run_game
    ;;
    # Command to clean untracked folders in project.
    # Example: ./run.sh -x         --OR--      ./run.sh -x untracked
    # Example: ./run.sh -x bin
    -x|--clean)
        clean_resources "$@"
    ;;
    # Command to delete all .core crash files from ENGINE repo or remove all docker containers active.
    # Example: ./run.sh -d build   --OR--      ./run.sh -d run
    # Example: ./run.sh -d stop    --OR--      ./run.sh -d clean
    -d|--docker)
        docker_cmds "${@}"
    ;;
    *)
        echo -e "${RED}ERROR:${NC} Invalid Option!: $1" >&2
        echo -e  "Options include:"
        echo -e " ${CYAN} -g ${NC} : generate files,    ${CYAN} -d ${NC} : dockerfile commands"
        echo -e " ${CYAN} -c ${NC} : compile code,      ${CYAN} -e ${NC} : editor,         ${CYAN} -m ${NC} : compile & run editor"
        echo -e " ${CYAN} -u ${NC} : run unit tests,    ${CYAN} -f ${NC} : run comp tests"
        echo -e " ${CYAN} -p ${NC} : package game,      ${CYAN} -r ${NC} : run game,       ${CYAN} -b ${NC} : package and run game"
        echo -e " ${CYAN} -x ${NC} : clean up"
        exit 1
    ;;
esac
