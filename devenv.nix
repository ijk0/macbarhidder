{ pkgs, lib, config, inputs, ... }:

{
  # https://devenv.sh/basics/
  env.GREET = "devenv";

  # https://devenv.sh/packages/
  packages = [
    pkgs.git
    pkgs.xcodegen
  ];

  # https://devenv.sh/languages/
  # languages.rust.enable = true;

  # https://devenv.sh/processes/
  # processes.dev.exec = "${lib.getExe pkgs.watchexec} -n -- ls -la";

  # https://devenv.sh/services/
  # services.postgres.enable = true;

  # https://devenv.sh/scripts/
  scripts.hello.exec = ''
    echo hello from $GREET
  '';

  scripts.dev.exec = ''
    xcodegen generate
    env -i HOME="$HOME" PATH="/usr/bin:/bin:/usr/sbin:/sbin:/Applications/Xcode.app/Contents/Developer/usr/bin" \
      DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer \
      xcodebuild -project MacBarHidder.xcodeproj -scheme MacBarHidder -configuration Debug -derivedDataPath .build build 2>&1 | tail -5
    rm -rf /Applications/MacBarHidder.app
    cp -R .build/Build/Products/Debug/MacBarHidder.app /Applications/MacBarHidder.app
    open /Applications/MacBarHidder.app
  '';

  scripts.test.exec = ''
    xcodegen generate
    env -i HOME="$HOME" PATH="/usr/bin:/bin:/usr/sbin:/sbin:/Applications/Xcode.app/Contents/Developer/usr/bin" \
      DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer \
      xcodebuild -project MacBarHidder.xcodeproj -scheme MacBarHidderTests -configuration Debug -derivedDataPath .build test 2>&1 | tail -20
  '';

  # https://devenv.sh/basics/
  enterShell = ''
    hello         # Run scripts directly
    git --version # Use packages
  '';

  # https://devenv.sh/tasks/
  # tasks = {
  #   "myproj:setup".exec = "mytool build";
  #   "devenv:enterShell".after = [ "myproj:setup" ];
  # };

  # https://devenv.sh/tests/
  enterTest = ''
    echo "Running tests"
    git --version | grep --color=auto "${pkgs.git.version}"
  '';

  # https://devenv.sh/git-hooks/
  # git-hooks.hooks.shellcheck.enable = true;

  # See full reference at https://devenv.sh/reference/options/
}
