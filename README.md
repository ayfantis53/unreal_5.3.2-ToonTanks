# TOON TANKS 5.3.2 

Tank game built in cpp (No Blueprints)


## Table of Contents

--------------------------------------------------------------

- [README.md](README.md)
    1. [Windows OS Development](#windows-os-development)
        1. [Setup For Developers](#1-setup-for-developers-windows)
        1. [Running Game](#2-development-running-game-windows)
        1. [Running Tests](#3-development-testing-game-windows)
    1. [Linux OS Development](#linux-os-development)
        1. [Setup For Developers](#1-setup-for-developers-linux)
        1. [Running Game](#2-development-running-game-linux)
        1. [Running Tests](#3-development-testing-game-linux)
    1. [Developer Notes](#developer-notes)
        1. [Troubleshooting](#troubleshooting)
        1. [Docker](#docker)


## Windows OS Development

--------------------------------------------------------------

### 1. Setup for Developers (windows)

[↑ Back to Table of Contents](#table-of-contents)

- Dependencies
    1. IDE
        -  Need Visual Studio Installed (Purple one)
    1. Build binaries
        - Need Epics Game Launcher installed
        - Need to install `Unreal Engine 5.3.2`
            * `Library` -> Yellow plus icon `Install New version of Unreal Engine`
- Unreal Editor
    1. Enable Shader Model 6 (SM6)
        - `Project Settings` -> `Platforms` -> `Linux` -> `Targeted RHIs`
    1. Animation Blueprints have to be found as classes and their paths have to have a **"_C"** at the end of the reference.

### 2. Development Running Game (windows)

- Developing Game.
    1. Compiling and Running Editor
        - Navigate to project path and right click `ToonTanks.uproject` -> `Unreal Engine Project`.
        - Select `Generate Visual Studio Project Files`.
        - Double click the **ToonTanks.sln**
        - In `Solution Explorer` under `Solution ToonTanks/Games/ToonTanks` left click
        - Select `Set as startup project`
        - press play `Local Windows Debugger`
- Package Game.
    1. Open Inreal Editor
        - navigate to the top near the play button where it says `Platforms`.
        - In dropdown hover over `Linux` and click `Package Project`.
        - Select location the executable folder to be saved to.
        - Wait for build to succeed.
        - Packaged Builds can be found `./package.tgz`.
- Run Game.
    1. Double click the Game in package.

### 3. Development Testing Game (windows)

- Run any amount of Unit test
    * Select `Tools` -> `Automation Tools` -> `UEUnitTests`
    * Check box any amount of tests you wish to run.

- Run any amount of Functional test
    * Select `Tools` -> `Automation Tools` -> `Projects` -> `FunctionalTests`
    * Select any amount of tests you wish to run.


## Linux OS Development

--------------------------------------------------------------

### 1. Setup for Developers (linux)

[↑ Back to Table of Contents](#table-of-contents)

- Dependencies
    1. Unreal Engine Binaries (need a github account)
        1. Navigate to [Unreal Github](https://github.com/EpicGames/UnrealEngine/tree/5.3.2-release)
        2. Clone Epic games Engine code:
            ```bash
            # Clone.
            git clone git@github.com:EpicGames/UnrealEngine.git
            ```
    1. Set `$UNREAL_PATH` env var:
        ```bash
        # Open bashrc
        code ~/.basrc

        # set path to wherever your binaries are located on your computer
        export `UNREAL_PATH=$PATH_TO_YOUR_BINARIES
        ```
    1. Build binaries:
        ```bash
        # Setup Engine Code.
        ./Setup.sh

        # Generate Engine code files.
        ./GenerateProjectFiles.sh

        # Build binaries.
        Engine/Build/BatchFiles/RunUAT.sh BuildGraph -target="Make Installed Build Linux" -script="Engine/Build"
        ```
    1. Enable Shader Model 6 (SM6)
        * `Project Settings` -> `Platforms` -> `Linux` -> `Targeted RHIs`
            - Animation Blueprints have to be found as classes and their paths have to have a **"_C"** at the end of the reference.
        
### 2. Development Running Game (linux)

- Developing Game.
    1. Compiling and Running Editor:
        ```bash
        ## Compile code.
        # Script command      -- OR --   raw command 
        # --------------------------------------------------------------------------------------------------------
        ./run.sh -c              ||      make ToonTanks

        ## Run Editor.
        # Script command      -- OR --   raw command 
        # ---------------------------------------------------------------------------------------------------------
        ./run.sh -e              ||      "${UNREAL_PATH}/Engine/Binaries/Linux/UnrealEditor" "${PWD}/ToonTanks.uproject"      
        ```
- Package Game.
    1. Package a ToonTank executable Game:
        ```bash
        # Command to package game code (BUILDTYPES are "Development", "DebugGame" or "Shipping").
        # Script command
        # ----------------------------------------------------------------------------------------
        ./run.sh -p $BUILD_TYPE 
        ```
- Run Game
    1. Linux folder is the location of the built game `./Linux/ToonTanks.sh`.
        ```bash
        # Command to launch game packaged game.
        # Script command       --OR--      raw command
        # ---------------------------------------------------------
        ./run.sh -r              ||      ./Linux/ToonTanks.sh
        ```
- Cleanup
    * Commands:
        ```bash
        # Cleanup folders: /.vscode, /Binaries, /Build, /DerivedDataCache, /Intermediate, /Linux, /Saved.
        ./run.sh -x

        # Cleanup all untracked folders/files (Everything in .gitignore file).
        ./run.sh -x untracked

        # Cleanup core files in $UNREAL_ENGINE binaries repo.
        ./run.sh -x bin

        # Cleanup all docker containers running and not running.
        ./run.sh -d stop

        # Cleanup all docker images.
        ./run.sh -d clean
        ```

### 3. Development Testing Game (linux)

- Running Tests
    1. Unit tests:
        ```bash
        # (Unit Tests) Run all.
        ./run.sh -u                                 

        # (Unit Tests) Run Single test.
        ./run.sh -u .ToonTanks.$COMP.$TEST_NAME    
        ```
    1. Functional tests:
        ```bash
        ## -------------- Headless Tests -------------- ## 

        # (Component Tests) Run all.
        ./run.sh -f

        # (Component Tests) Run Single test.
        ./run.sh -f $TEST_NAME
        
        ## -------------- Editor Tests --------------- ## 

        # (Component Tests EDITOR) Run all.
        ./run.sh -f EDITOR

        # (Component Tests EDITOR) Run Single test.
        ./run.sh -f $TEST_NAME EDITOR
        ``` 

## Developer Notes

--------------------------------------------------------------

[↑ Back to Table of Contents](#table-of-contents)

### Troubleshooting
- Check nvidia and vulkan drivers:
    ```bash
    # provides monitoring and management capabilities for each of NVIDIA's Tesla, Quadro, GRID and GeForce devices
    nvidia-smi

    # display detailed information about the Vulkan API support on a system
    vulkaninfo

    # Confirm if the container can communicate with the driver.
    docker run -it --gpus all unreal-test nvidia-smi -L
    ```

### Docker
- Files to update
    * Add `bOverrideBuildEnvironment = true;` to `project.target.cs` file.
- Unreal Image
    * [Epic Unreal Images](https://github.com/orgs/epicgames/packages/container/package/unreal-engine) for most recent images.
        ```bash
        ## Login to Github that is subscribed to UnrealEngine repo.
        echo <git_hub_token> | docker login ghcr.io -u <Github_username> --password-stdin

        ## Build Image for game
        # Script command    --OR--    raw command
        # ----------------------------------------------------------------------------------------
        ./run.sh -d build     ||      docker build -t unreal-test .

        ## Run Image for game
        docker run -it --rm --gpus all --network host --entrypoint=bash unreal-test
        ```