package test

import (
	"bytes"
	"testing"
)

// eachFrame runs f on test/frame.asm with the defaults and with every switch on.
func eachFrame(t *testing.T, f func(t *testing.T, p *prog, switches bool)) {
	for name, flags := range variants {
		t.Run(name, func(t *testing.T) { f(t, loadFile(t, "test/frame.asm", flags...), flags != nil) })
	}
}

func (p *prog) colour(col, row int) byte { return p.m.ram[0xd800+row*40+col] & 0x0f }

func TestFrameText(t *testing.T) {
	eachFrame(t, func(t *testing.T, p *prog, switches bool) {
		p.m.ram[0x400+999], p.m.ram[0xd800] = 0x41, 9
		p.call("clear_screen", 0, 0, 0)
		if p.m.ram[0x400+999] != 0x20 || p.m.ram[0xd800] != 0 {
			t.Fatal("clear_screen")
		}
		if (p.peek("hook_cls", 0) == 1) != switches {
			t.Fatal("ACMELIB_CLS_POST")
		}
		for i, v := range []byte{12, 3, 7, 4} {
			p.poke([]string{"prow", "pcol", "pcolor", "plen"}[i], 0, v)
		}
		p.poke("txtlo", 0, byte(p.addr("txt_at")))
		p.poke("txthi", 0, byte(p.addr("txt_at")>>8))
		p.call("print_text", 0, 0, 0)
		if !bytes.Equal(p.screen(3, 12, 4), []byte{1, 20, 32, 1}) || p.colour(6, 12) != 7 {
			t.Fatalf("print_text: %v", p.screen(3, 12, 4))
		}
		p.call("row_ptr", 0, 24, 0)
		if p.peek("scrlo", 0) != 0xc0 || p.peek("scrhi", 0) != 0x07 || p.peek("colhi", 0) != 0xdb {
			t.Fatal("row_ptr: row 24")
		}
		for i, v := range []byte{2, 1, 5, 2} {
			p.poke([]string{"bigrow", "bigcol", "bigcolor", "biglen"}[i], 0, v)
		}
		p.call("draw_big", 0, 0, 0)
		if !bytes.Equal(p.screen(1, 2, 7), []byte{0x20, 0xa0, 0x20, 0x20, 0xa0, 0xa0, 0xa0}) ||
			!bytes.Equal(p.screen(1, 6, 7), []byte{0xa0, 0x20, 0xa0, 0x20, 0x20, 0xa0, 0x20}) || p.colour(2, 2) != 5 {
			t.Fatalf("draw_big: %x / %x", p.screen(1, 2, 7), p.screen(1, 6, 7))
		}
		p.poke("washphase", 0, 0)
		p.call("wash_title", 0, 0, 0)
		if p.colour(2, 2) != 2 || p.colour(0, 2) != 0 {
			t.Fatalf("wash_title: the blocks of row 2 take washtbl[1], %d", p.colour(2, 2))
		}
	})
}

func TestFrameInput(t *testing.T) {
	eachFrame(t, func(t *testing.T, p *prog, switches bool) {
		p.m.port2 = 0xff &^ 0x01 // joystick 2 up
		p.call("read_joy", 0, 0, 0)
		want := byte(0x01)
		if switches {
			want = 0x0a // the script byte
		}
		if p.c.Reg.A != want || p.peek("joyb", 0) != want {
			t.Fatalf("read_joy: %02x", p.c.Reg.A)
		}
		edge := func(fire bool) byte {
			v := byte(0)
			if fire {
				v = 0x10
			}
			p.poke("fire_in", 0, v)
			p.call("start_edge", 0, 0, 0)
			return p.c.Reg.A
		}
		if edge(true) != 1 || edge(true) != 0 || edge(false) != 0 || edge(true) != 1 {
			t.Fatal("start_edge: only the press counts")
		}
		p.poke("seed", 0, 0xa7)
		seen := map[byte]bool{}
		for i := 0; i < 40; i++ {
			p.m.ram[0xdc04] = byte(i * 37)
			p.call("rand8", 0, 0, 0)
			seen[p.c.Reg.A] = true
		}
		if len(seen) < 20 {
			t.Fatalf("rand8: %d values in 40 calls", len(seen))
		}
	})
}

func TestFrameSound(t *testing.T) {
	eachFrame(t, func(t *testing.T, p *prog, switches bool) {
		p.call("sfx_init", 0, 0, 0)
		if p.m.ram[0xd418] != 0x0f {
			t.Fatal("sfx_init: volume")
		}
		p.call("sfx_play", 1, 0, 0)
		if p.m.ram[0xd401] != 0x20 || p.m.ram[0xd404] != 0x21 || p.peek("sfx_timer", 0) != 0x0a {
			t.Fatal("sfx_play")
		}
		if _, shadow := p.sym["sfx_ctrl"]; shadow == switches {
			t.Fatal("ACMELIB_SFX1_NOSHADOW")
		}
		p.call("sfx_update", 0, 0, 0)
		if p.m.ram[0xd401] != 0x24 {
			t.Fatalf("sfx_update: the slide, %02x", p.m.ram[0xd401])
		}
		for i := 0; i < 9; i++ {
			p.call("sfx_update", 0, 0, 0)
		}
		if p.m.ram[0xd404] != 0 || p.m.ram[0xd401] != 0 {
			t.Fatal("sfx_update: silent at the end")
		}

		p.call("music_init", 0, 0, 0)
		p.call("music_play", 0, 0, 0)
		if p.peek("mus_on", 0) != 1 {
			t.Fatal("music_play")
		}
		notes := map[byte]bool{}
		for f := 0; f < 40; f++ {
			p.call("music_update", 0, 0, 0)
			notes[p.m.ram[0xd40f]] = true // voice 3 pitch high byte
		}
		if len(notes) < 3 || p.m.ram[0xd412]&0xf0 != 0x40 {
			t.Fatalf("music_update: voice 3 plays the melody on a pulse (%d pitches, ctrl %02x)", len(notes), p.m.ram[0xd412])
		}
		p.call("music_stop", 0, 0, 0)
		if p.peek("mus_on", 0) != 0 || p.m.ram[0xd412] != 0 {
			t.Fatal("music_stop")
		}
		p.poke("opt_music", 0, 0)
		p.call("music_play", 0, 0, 0)
		if p.peek("mus_on", 0) != 0 {
			t.Fatal("music_play: muted")
		}
	})
}

func TestFrameScreens(t *testing.T) {
	eachFrame(t, func(t *testing.T, p *prog, switches bool) {
		p.call("intro_init", 0, 0, 0)
		if p.screen(6, 3, 8)[0] != 0xa0 || p.screen(6, 4, 8)[0] != 0x20 || p.screen(6, 4, 8)[3] != 0xa0 {
			t.Fatalf("intro_init: the T, %x", p.screen(6, 3, 8))
		}
		if p.colour(6, 3) != 7 || p.screen(13, 13, 1)[0] != 20 {
			t.Fatal("intro_init: ink and the name")
		}
		if (p.peek("hook_pre", 0) == 1 && p.peek("hook_post", 0) == 1) != switches {
			t.Fatal("TTG_INTRO_PRE / POST_CLEAR")
		}
		if p.m.LoadAddress(p.addr("upd")) != p.addr("intro_update") {
			t.Fatal("intro_init: setupd")
		}
		for i := 0; i < 250; i++ {
			p.call("intro_update", 0, 0, 0)
		}
		if p.peek("next_count", 0) != 1 {
			t.Fatal("intro_update: moves on after INTRO_TIME")
		}
		p.call("credits_init", 0, 0, 0)
		if p.screen(0, 0, 1)[0] != 0xa0 || p.screen(8, 12, 1)[0] != 26 || p.colour(8, 12) != 7 {
			t.Fatal("credits_init: the bars and crew line 0")
		}
		p.poke("fire_in", 0, 0)
		p.call("credits_update", 0, 0, 0)
		p.poke("fire_in", 0, 0x10)
		p.call("credits_update", 0, 0, 0)
		if p.peek("next_count", 0) != 2 {
			t.Fatal("credits_update: fire goes on")
		}
	})
}

func TestPlus4Sound(t *testing.T) {
	p := loadFile(t, "test/plus4.asm")
	p.call("sfx_init", 0, 0, 0)
	p.call("sfx_play", 1, 0, 0)
	if p.m.ram[0xff11] != 0x68 || p.m.ram[0xff0f] != 0x1c || p.m.ram[0xff10] != 0x03 {
		t.Fatalf("sfx_play: noise at full volume, %02x %02x %02x", p.m.ram[0xff11], p.m.ram[0xff0f], p.m.ram[0xff10])
	}
	p.call("sfx_update", 0, 0, 0)
	if p.m.ram[0xff0f] != 0x28 {
		t.Fatalf("sfx_update: the slide, %02x", p.m.ram[0xff0f])
	}
	for i := 0; i < 9; i++ {
		p.call("sfx_update", 0, 0, 0)
	}
	if p.m.ram[0xff11] != 0 {
		t.Fatal("sfx_update: silent at the end")
	}
}
