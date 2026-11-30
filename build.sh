echo "#!/bin/bash" > build.sh
echo "set -e" >> build.sh
echo 'if [ ! -d "$HOME/flutter" ]; then' >> build.sh
echo '  git clone https://github.com/flutter/flutter.git -b stable --depth 1 $HOME/flutter' >> build.sh
echo 'fi' >> build.sh
echo 'export PATH="$PATH:$HOME/flutter/bin"' >> build.sh
echo 'flutter --version' >> build.sh
echo 'flutter pub get' >> build.sh
echo 'flutter build web --release' >> build.sh