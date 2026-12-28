# openfpga-gametank
GameTank for the Analogue Pocket

The GameTank is an 8-bit game console based on the W65C02S, a 6502-family CPU from Western Design Center. It has a 128×100 pixel display with 200 unique colors -Clyde (https://wiki.gametank.zone/) 

<p align="center">
  <table align="center">
    <tr>
      <td><img src="https://github.com/clydeshaffer/gametank/blob/main/Docs/PackagingLabels/PackagingV2/box_top.png?raw=true" width="1152";"></td>
    </tr>
  </table>
</p>

ROMS/carts: This repo does roms for convenience, default file extensions supported by data.json are .gtr; they go to (Drive letter aka D or E, NOT C drive):\Assets\gametank\common. If you use linux, then it's different but still Assets/gametank/common. 

AI use: Yes this is made with ai, but NOT a slop core, this uses mostly human modules (Arlet 6502 by Arlet Ottens and Anders). I wrote this myself. I hand tested all roms, everything should work; if not submit issues or pull requests please. For those curious, I mostly used DeepSeek V4.1 Flash 10/17 max reasoning in freebuff. 

Credits: Dyreschlock for the great platform image. Clyde Shaffer for GameTank itself and docs. Arlet Ottens and Anders for the 6502 cpu. Nikiiv for the MiSTer core (https://github.com/nikiiv/GameTank_MiSTer), Jotego/JT for jt74 (https://github.com/jotego/jtcores/blob/master/modules/jtframe/hdl/jt74.v) and many more.

Licenses: I am not a lawyer, but some components of this used GPLv3 and that is why this is GPLv3
