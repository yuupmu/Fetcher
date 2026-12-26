#!/bin/zsh
# Fetcher.app 을 만들어 현재 폴더에 둡니다. --release 를 붙이면 Apple 칩·인텔 겸용으로 만들고 Fetcher.zip 도 만듭니다
set -e; cd "$(dirname "$0")"
# 배포용에는 빌드한 사람의 폴더 경로가 남지 않게 합니다
if [ "$1" = --release ]; then
  for a in arm64 x86_64; do swift build -c release --triple $a-apple-macosx14.0 --scratch-path .build/$a -Xswiftc -gnone -Xswiftc -file-prefix-map -Xswiftc "$PWD=."; done
else swift build -c release; fi
A=Fetcher.app; [ -d $A ] && rm -r $A; mkdir -p $A/Contents/{MacOS,Resources}
if [ "$1" = --release ]; then lipo -create .build/{arm64,x86_64}/release/Fetcher -output $A/Contents/MacOS/Fetcher; strip -S -x $A/Contents/MacOS/Fetcher; else cp .build/release/Fetcher $A/Contents/MacOS/; fi
cp AppIcon.icns $A/Contents/Resources/
cat > $A/Contents/Info.plist <<'P'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleName</key><string>Fetcher</string><key>CFBundleExecutable</key><string>Fetcher</string>
<key>CFBundleIdentifier</key><string>local.fetcher.samples</string><key>CFBundleIconFile</key><string>AppIcon</string>
<key>CFBundlePackageType</key><string>APPL</string><key>CFBundleShortVersionString</key><string>1.1</string><key>CFBundleVersion</key><string>2</string><key>CFBundleDevelopmentRegion</key><string>en</string>
<key>CFBundleLocalizations</key><array><string>en</string><string>ko</string><string>ja</string><string>zh-Hans</string><string>zh-Hant</string><string>es</string><string>fr</string><string>de</string></array>
<key>LSMinimumSystemVersion</key><string>14.0</string><key>NSHighResolutionCapable</key><true/><key>LSApplicationCategoryType</key><string>public.app-category.music</string>
<key>NSDocumentsFolderUsageDescription</key><string>Needed to read the sample folders you add.</string>
<key>NSDesktopFolderUsageDescription</key><string>Needed to read the sample folders you add.</string>
<key>NSDownloadsFolderUsageDescription</key><string>Needed to read the sample folders you add.</string>
<key>NSRemovableVolumesUsageDescription</key><string>Needed to read the sample folders you add.</string>
</dict></plist>
P
codesign --force -s - $A && codesign --verify --strict $A && echo "built $A"
if [ "$1" = --release ]; then rm -f Fetcher.zip; ditto -c -k --norsrc --noextattr --noqtn --noacl --keepParent $A Fetcher.zip; echo "built Fetcher.zip"; fi
