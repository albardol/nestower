# Ferramentas: ca65 e ld65 (suíte cc65) e python3
CA65     ?= ca65
LD65     ?= ld65
PYTHON   ?= python3
EMULATOR ?= fceux
# fases, cenário e torres vêm do arquivo de configuração. TILES e TOWERS podem
# ser trocados na linha de comando: make TILES=caminho/da/folha.png
CONFIG   ?= game.config
setting   = $(shell $(PYTHON) tools/config.py $(CONFIG) $(1))
TILES    ?= $(call setting,tiles)
TOWERS   ?= $(call setting,towers)
MAPS     := $(call setting,levels)
ENEMIES  := $(call setting,enemies)
TITLE    ?= $(call setting,title)
TITLE_SPRITES ?= $(call setting,title_sprites)

BUILD := build
ROM   := $(BUILD)/nestower.nes
SRC   := $(wildcard src/*.s)
OBJ   := $(SRC:src/%.s=$(BUILD)/%.o)
INC   := $(wildcard include/*.inc)
GEN   := $(BUILD)/.generated
TOWERS_CHR := $(BUILD)/towers.chr
TOWERS_STAMP := $(BUILD)/.towers
STAMP := $(BUILD)/.tiles
MUSIC := assets/sounds/castle-siege.txt
MUSIC_INC := $(BUILD)/music.inc
# na ordem das constantes SFX_* de include/common.inc
SFX := $(patsubst %,assets/sounds/%.txt,sfx-tower-build sfx-tower-upgrade sfx-tower-sell \
	sfx-dragon-arrival sfx-life-lost jingle-victory)

all: $(ROM)

# só muda quando TILES muda, para regerar mesmo que a outra folha seja mais antiga
$(STAMP): FORCE
	@mkdir -p $(BUILD)
	@echo '$(CONFIG) $(TILES) $(MAPS) $(ENEMIES) $(TITLE) $(TITLE_SPRITES)' | cmp -s - $@ || echo '$(CONFIG) $(TILES) $(MAPS) $(ENEMIES) $(TITLE) $(TITLE_SPRITES)' > $@

$(GEN): tools/gen_assets.py tools/title.py $(TITLE) $(TITLE_SPRITES) tools/tiles.py tools/png.py tools/nes_colors.py tools/config.py tools/gen_balance.py $(CONFIG) $(TILES) $(STAMP) $(MAPS) $(ENEMIES)
	@mkdir -p $(BUILD)
	$(PYTHON) tools/gen_balance.py $(CONFIG) $(BUILD)
	$(PYTHON) tools/gen_assets.py $(CONFIG) $(BUILD) $(TILES)
	@touch $@

$(TOWERS_STAMP): FORCE
	@mkdir -p $(BUILD)
	@echo '$(TOWERS)' | cmp -s - $@ || echo '$(TOWERS)' > $@

$(TOWERS_CHR): tools/gen_towers.py tools/png.py tools/tiles.py tools/nes_colors.py $(TOWERS) $(TOWERS_STAMP)
	$(PYTHON) tools/gen_towers.py $(TOWERS) $@

$(MUSIC_INC): tools/gen_music.py $(MUSIC) $(SFX)
	@mkdir -p $(BUILD)
	$(PYTHON) tools/gen_music.py $(MUSIC) $@ $(SFX)

# towers.inc sai junto com towers.chr
$(BUILD)/%.o: src/%.s $(INC) $(GEN) $(TOWERS_CHR) $(MUSIC_INC)
	$(CA65) -g -I include -I $(BUILD) --bin-include-dir $(BUILD) -o $@ $<

$(ROM): $(OBJ) nrom.cfg
	$(LD65) -C nrom.cfg -m $(BUILD)/nestower.map -Ln $(BUILD)/nestower.lbl -o $@ $(OBJ)

run: $(ROM)
	$(EMULATOR) $(ROM)

test: $(ROM)
	$(PYTHON) tests/run_tests.py $(ROM) $(CONFIG) $(TILES) $(TOWERS)

clean:
	rm -rf $(BUILD)

.PHONY: all run test clean FORCE
