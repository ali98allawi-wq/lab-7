# ينشر المجسمات بفرع art في mazad-update: كل ملف باسمه وبصمته
set -e
cd "$(dirname "$0")/.."; R=$PWD; python3 tools/art.py
rm -rf /tmp/artb; git clone -q --no-checkout ../mazad-update /tmp/artb; cd /tmp/artb
git remote set-url origin "$(git -C $R/../mazad-update remote get-url origin)"
if git fetch -q origin art 2>/dev/null; then git checkout -q -B art FETCH_HEAD; else git checkout -q --orphan art; git rm -rfq --cached . 2>/dev/null || true; rm -rf ./*; fi
cat > CREDITS.txt <<'C'
مزاد السيارات - Credits

Vehicle and interior 3D models (sedan, saloon, supercar, pickup, roadsters, trucks,
motorcycles, scooter, bedroom suite): vinish.dev, licensed under CC BY 4.0
https://creativecommons.org/licenses/by/4.0/
Changes: simplified, recoloured and converted to a compact format.

Human base meshes and seated animation: Quaternius (quaternius.com), CC0 1.0

Characters and motion capture animations: Microsoft Rocketbox Avatar Library
https://github.com/microsoft/Microsoft-Rocketbox (simplified and converted)

Footsteps: Fantozzi and Kenney, CC0 1.0

Sounds from freesound.org, CC0 1.0, cut and mixed: unfa, Dave Welsh, Cornwallis89
(recorded by Aaron Port), supersnd, qubodup, be_a_hero_not_a_patriot, mickyman5000,
AlexanderChe, AndrewAlexander, cabled_mess, GiocoSound, florianreichelt, brandondelehoy,
16GPanskasSoun_David, Defelozedd94, FreeCarSoundsGaming, NachtmahrTV, SpeedyVelcro,
adamdavidsmith, BlondPanda, Emulius, audible-edge, Khensi, zeerat, SoundDesignForYou,
soundofsong, kyles

Two radio tracks from Pixabay (Pixabay Content License): "Middle East Ramadan" by
BFCMusic and "Sad" by AtlasAudio. The other radio and menu music was composed for this game.

MIT License

Copyright (c) 2020 Microsoft

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE
C
for f in $R/art/*.m3d; do n=$(basename $f .m3d); h=$(sha256sum $f | cut -c1-8); cp $f $n-$h.m3d; done
git add -A; git -c user.name=Claude -c user.email=noreply@anthropic.com commit -qm "art" || true; git push -q origin art; ls
