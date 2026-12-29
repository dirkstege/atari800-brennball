# BRENNBALL – Atari 800 XL

**STEGEMANN SOFTWARE · 2026**  
Version 1.0.0 RC1 (Testfassung für Atari800 und Originalhardware)

BRENNBALL ist ein Survival-Arcade-Spiel für einen oder zwei Spieler. Weiche den weißen Bällen aus. Pro überlebter Sekunde erhält jeder aktive Spieler einen Punkt. Alle 20 Sekunden erscheint ein neuer Ball, bis maximal 16 Bälle aktiv sind.


<p align="center">
  <img src="screenshot/Brennball%20in%20der%20Retro-Arena.png" width="360" alt="BRENNBALL Cover">
</p>

## Spielbilder

<p align="center">
  <img src="screenshot/scrennshot1.png" width="32%" alt="Screenshot 1">
  <img src="screenshot/scrennshot2.png" width="32%" alt="Screenshot 2">
  <img src="screenshot/scrennshot3.png" width="32%" alt="Screenshot 3">
</p>

## Starten unter Linux Mint

Die Datei `BRENNBALL.XEX` enthält den vollständigen nativen Starter, die Spielroutine und die Titelgrafik. Atari BASIC und eine externe BIN-Datei sind nicht erforderlich.

```bash
cd ~/Atari800/Programme/Brennball
atari800 -pal -nobasic -H1 "$PWD" -hreadwrite -kbdjoy0 -kbdjoy1 -run BRENNBALL.XEX
```

Ohne Dateispeicherung reicht:

```bash
atari800 -pal -nobasic -run BRENNBALL.XEX
```

Im Menü `1` oder `2` auf der normalen Tastatur wählen. Auf einem Original-Atari werden die Spieler über die Joystick-Ports 1 und 2 gesteuert. Im Atari800-Emulator muss die dort definierte Keyboard-Joystick-Belegung aktiv sein (bei Dirk: P1 Nummernblock 4/6/8/2, P2 7/9/÷/5).

Beim GAME OVER zurück zum Menü: FIRE oder eine Taste. Die Highscore-Datei `BRENNBAL.HI` entspricht dem Format von V0.9.3 (2 Bytes, Little Endian). Im Emulator wird H1: genutzt. Ist kein H:-Handler vorhanden, versucht der Starter D1:. Wenn keine beschreibbare Ablage vorhanden ist, bleibt der Rekord innerhalb der laufenden Sitzung erhalten.

## Originalhardware

Die XEX verwendet 6502-Code und die Atari-XL/XE-OS-VBI; ausgelegt auf PAL (50 Hz), 64 KB RAM. Über DOS oder einen kompatiblen XEX-Loader starten, BASIC ausschalten. Bei klassischem 8.3-Dateinamen kann `BRENNBALL.XEX` in `BRENNBAL.XEX` umbenannt werden. Die Hardware- und DOS-Kompatibilität muss noch praktisch geprüft werden.

## Quellcode

- `src/`: der unveränderte Assembler-Spielkern V0.9.3, einschließlich Software-Bällen, POKEY-Sounds und Zufall.
- `native/standalone.asm`: neuer nativer XEX-Starter ohne BASIC.
- `native/graphics.inc`, `native/generated.inc`: automatisch erzeugte Bilddaten und Adressen.
- `BRENNBALL.LST` / `BRENNBALL.BIN`: unveränderte BASIC-Fassung V0.9.3 als Sicherung.
- `build_xex.py`: baut die vollständige XEX aus dem Quellcode; Python 3, keine Zusatzpakete.
- `tools/asm6502.py`: mitgelieferter kleiner 6502-Assembler für den verwendeten Befehlssatz und die Direktiven.
- `tools/test_xex.py`: CPU-Level-Funktionstests mit nachgebildeten OS-Ein-/Ausgaben.

```bash
python3 build_xex.py
python3 tools/test_xex.py
```

Das Build-Skript erzeugt `dist/BRENNBALL.XEX`. Der Assembler-Spielkern ist Byte für Byte mit der getesteten Originaldatei V0.9.3 identisch. Für eine separate Übersetzung mit cc65/ca65 steht weiterhin die originale Linker-Konfiguration in `src/movement.cfg` zur Verfügung. Der native Starter ist für ca65-Syntax geschrieben; `native/standalone.cfg` beschreibt seinen Ladebereich. Die Grafik-Includes werden durch `build_xex.py` erzeugt.

### Speicheraufteilung

| Adressen | Nutzung |
|---|---|
| $2000–$3FFF | Nativer Starter und statische Daten (reserviert) |
| $4000–$4FFF | Unveränderliche Kopie der Spielroutine für Neustarts |
| $5000–$53FF | Vorlage Ergebnisbildschirm |
| $6036 | ANTIC Display List des Spielfelds |
| $6150–$7F4F | Spielfeld-Bitmap, 320 × 192 px |
| $8000–$8FEF | Spielroutine, veränderbarer Zustand |
| $8FF0–$8FFF | Parameter, Timer und Scores |
| $9000–$97FF | Player-Missile-Grafik |
| $9800–$99FF | Menü-Zeichensatz |
| $9A00–$9AFF | Menüzeichen |
| $9B00–$9BFF | Menü-/Ergebnis-Display-List |
| $9C00–$9FFF | Ergebnis-Textbildschirm |

## Teststatus

Die automatisierten CPU-Level-Tests prüfen XEX-Segmente, Startadresse, Titelbilddaten, Initialisierung von Einzel- und Zweispielermodus, Rahmen und Sprites im Speicher, Stack-Aufruf des Spielkerns, zweite/dritte Ballgeneration, Punktestand, Zeitformat, Gewinner, Unentschieden, Neustart und Highscore-Logik (einschließlich fehlender Schreibrechte und D1:-Fallback). Die CPU-Tests bilden den OS-Takt und Dateizugriff nach; sie ersetzen keinen Test mit Atari800 oder Originalhardware. Darstellung, tatsächlicher POKEY-Ton, Timing unter voller Ballzahl und realer Dateizugriff sind noch zu verifizieren. Deshalb RC1 statt endgültig getestete Version 1.0.0.
