// The self-test of acmelib: test/main.asm (the board games' modules), test/frame.asm (the
// Blessing frame's) and test/plus4.asm are assembled with ACME, twice
// (the defaults and every switch on), and their routines are called one by one on an
// emulated 6502 with the C64's chips stubbed in memory.
package test

import (
	"bufio"
	"os"
	"os/exec"
	"path/filepath"
	"regexp"
	"strconv"
	"testing"

	"github.com/beevik/go6502/cpu"
)

const sentinel = 0xfff0 // the return address of a call: reaching it ends the call

// machine is 64K of RAM with the chip registers a test sets: CIA 1's ports and the
// Ultimate's Command Interface.
type machine struct {
	ram          [65536]byte
	port1, port2 byte // CIA 1 port B / A as read (active low)
	uciID        byte
}

func (m *machine) LoadByte(a uint16) byte {
	switch a {
	case 0xdc00:
		return m.port2
	case 0xdc01:
		return m.port1
	case 0xdf1d:
		return m.uciID
	}
	return m.ram[a]
}
func (m *machine) LoadBytes(a uint16, b []byte) {
	for i := range b {
		b[i] = m.LoadByte(a + uint16(i))
	}
}
func (m *machine) LoadAddress(a uint16) uint16 {
	return uint16(m.LoadByte(a)) | uint16(m.LoadByte(a+1))<<8
}
func (m *machine) StoreByte(a uint16, v byte) { m.ram[a] = v }
func (m *machine) StoreBytes(a uint16, b []byte) {
	for i, v := range b {
		m.ram[a+uint16(i)] = v
	}
}
func (m *machine) StoreAddress(a uint16, v uint16) {
	m.ram[a] = byte(v)
	m.ram[a+1] = byte(v >> 8)
}

type prog struct {
	t   *testing.T
	m   *machine
	c   *cpu.CPU
	sym map[string]uint16
}

var symLine = regexp.MustCompile(`^\s*(\w+)\s*=\s*\$([0-9a-f]+)`)

// load assembles test/main.asm with the given ACME flags and loads it.
func load(t *testing.T, flags ...string) *prog {
	t.Helper()
	return loadFile(t, "test/main.asm", flags...)
}

// loadFile assembles one test program (a path from the lib's root) and loads it.
func loadFile(t *testing.T, file string, flags ...string) *prog {
	t.Helper()
	dir := t.TempDir()
	out, syms := filepath.Join(dir, "test.prg"), filepath.Join(dir, "sym.txt")
	args := append([]string{"-f", "cbm", "-l", syms, "-o", out}, flags...)
	cmd := exec.Command("acme", append(args, file)...)
	cmd.Dir = ".."
	if b, err := cmd.CombinedOutput(); err != nil {
		t.Fatalf("acme %v: %v\n%s", flags, err, b)
	}
	data, err := os.ReadFile(out)
	if err != nil {
		t.Fatal(err)
	}
	p := &prog{t: t, m: &machine{port1: 0xff, port2: 0xff}, sym: map[string]uint16{}}
	base := uint16(data[0]) | uint16(data[1])<<8
	copy(p.m.ram[base:], data[2:])
	p.m.ram[0xff9f] = 0x60                                            // SCNKEY: rts
	p.m.ram[0xffe4], p.m.ram[0xffe5], p.m.ram[0xffe6] = 0xa9, 0, 0x60 // GETIN: lda #0, rts
	p.m.ram[0xea81] = 0x60                                            // IRQ_EXIT: back to the caller
	f, err := os.Open(syms)
	if err != nil {
		t.Fatal(err)
	}
	defer f.Close()
	s := bufio.NewScanner(f)
	for s.Scan() {
		if m := symLine.FindStringSubmatch(s.Text()); m != nil {
			v, _ := strconv.ParseUint(m[2], 16, 16)
			p.sym[m[1]] = uint16(v)
		}
	}
	p.c = cpu.NewCPU(cpu.NMOS, p.m)
	return p
}

func (p *prog) addr(name string) uint16 {
	a, ok := p.sym[name]
	if !ok {
		p.t.Fatalf("no symbol %s", name)
	}
	return a
}

func (p *prog) peek(name string, off int) byte    { return p.m.ram[p.addr(name)+uint16(off)] }
func (p *prog) poke(name string, off int, v byte) { p.m.ram[p.addr(name)+uint16(off)] = v }

// call runs routine name with A, X, Y as a JSR would, until it returns.
func (p *prog) call(name string, a, x, y byte) {
	p.t.Helper()
	p.c.Reg.A, p.c.Reg.X, p.c.Reg.Y = a, x, y
	p.c.Reg.SP = 0xff
	ret := uint16(sentinel - 1)
	p.m.ram[0x1ff], p.m.ram[0x1fe] = byte(ret>>8), byte(ret)
	p.c.Reg.SP = 0xfd
	p.c.SetPC(p.addr(name))
	for n := 0; p.c.Reg.PC != sentinel; n++ {
		if n > 200000 {
			p.t.Fatalf("%s did not return (PC $%04x)", name, p.c.Reg.PC)
		}
		p.c.Step()
	}
}

func (p *prog) screen(col, row, n int) []byte {
	a := 0x400 + row*40 + col
	return p.m.ram[a : a+n]
}

var variants = map[string][]string{"defaults": nil, "switches": {"-DSWITCHES=1"}}

func each(t *testing.T, f func(t *testing.T, p *prog, switches bool)) {
	for name, flags := range variants {
		t.Run(name, func(t *testing.T) { f(t, load(t, flags...), flags != nil) })
	}
}

func TestScreen(t *testing.T) {
	each(t, func(t *testing.T, p *prog, switches bool) {
		p.call("clear_screen", 0, 0, 0)
		col := byte(15)
		if switches {
			col = 1
		}
		if p.m.ram[0x400+999] != 32 || p.m.ram[0xd800+500] != col {
			t.Fatalf("clear_screen: $%02x in colour %d", p.m.ram[0x400+999], p.m.ram[0xd800+500])
		}
		p.poke("text_col", 0, 7)
		hello := p.addr("text_hello")
		p.call("set_text", byte(hello), byte(hello>>8), 0)
		p.call("print", 0, 3, 2)
		if string(p.screen(3, 2, 5)) != "\x08\x05\x0c\x0c\x0f" || p.m.ram[0xd800+2*40+3] != 7 {
			t.Fatalf("print: % x", p.screen(3, 2, 5))
		}
		p.call("print_centre", 0, 0, 4)
		if p.screen(18, 4, 1)[0] != 8 {
			t.Fatalf("print_centre: % x", p.screen(16, 4, 8))
		}
		p.call("print_num2", 42, 10, 6)
		if string(p.screen(10, 6, 2)) != "42" {
			t.Fatalf("print_num2: %q", p.screen(10, 6, 2))
		}
		p.call("print_hex", 0xa7, 0, 7)
		if string(p.screen(0, 7, 2)) != "\x017" {
			t.Fatalf("print_hex: % x", p.screen(0, 7, 2))
		}
		p.call("num_to_dec", 0x39, 0x30, 0) // 12345
		if string(p.m.ram[p.addr("numbuf"):p.addr("numbuf")+5]) != "12345" {
			t.Fatalf("num_to_dec: %q", p.m.ram[p.addr("numbuf"):p.addr("numbuf")+6])
		}
		p.m.ram[p.addr("tmp5")], p.m.ram[p.addr("tmp1")], p.m.ram[p.addr("tmp2")] = 3, 20, 8
		p.call("print_num", 0x39, 0x30, 0)
		if string(p.screen(20, 8, 3)) != "345" {
			t.Fatalf("print_num: %q", p.screen(20, 8, 3))
		}
		p.poke("frame_w", 0, 2)
		p.poke("frame_h", 0, 1)
		p.call("draw_frame", 0, 30, 10)
		if string(p.screen(30, 10, 4)) != "\x50\x51\x51\x52" || p.screen(30, 11, 1)[0] != 0x53 || p.screen(33, 12, 1)[0] != 0x57 {
			t.Fatalf("draw_frame: % x / % x / % x", p.screen(30, 10, 4), p.screen(30, 11, 4), p.screen(30, 12, 4))
		}
		p.call("clear_rows", 0, 10, 12)
		if p.screen(30, 10, 1)[0] != 32 || p.screen(30, 12, 1)[0] != 0x55 {
			t.Fatal("clear_rows: rows 10-11 cleared, 12 kept")
		}
	})
}

func TestInput(t *testing.T) {
	each(t, func(t *testing.T, p *prog, switches bool) {
		p.m.port2 = 0xff &^ 0x10 // fire in port 2
		p.m.port1 = 0xff &^ 0x01 // up in port 1
		p.call("read_input", 0, 0, 0)
		if p.peek("joy", 0) != 0x10 || p.peek("joy_new", 0) != 0x10 {
			t.Fatalf("joy %02x new %02x", p.peek("joy", 0), p.peek("joy_new", 0))
		}
		if j1 := p.peek("joy1", 0); (j1 == 1) != switches {
			t.Fatalf("joy1 %02x with switches=%v", j1, switches)
		}
		p.call("read_input", 0, 0, 0)
		if p.peek("joy_new", 0) != 0 {
			t.Fatal("held fire is not new")
		}
		p.call("any_press", 0, 0, 0)
		if p.c.Reg.Carry {
			t.Fatal("any_press without a new press")
		}
	})
}

func TestSound(t *testing.T) {
	each(t, func(t *testing.T, p *prog, switches bool) {
		p.poke("sfx_left", 0, 9)
		p.call("sound_init", 0, 0, 0)
		if p.m.ram[0xd418] != 0x0f {
			t.Fatal("sound_init: volume")
		}
		if (p.peek("sfx_left", 0) == 0) != switches {
			t.Fatal("ACMELIB_SFX_RESET")
		}
		p.call("sfx", 1, 0, 0)
		if p.m.ram[0xd40f] != 0x10 || p.m.ram[0xd412] != 0x21 || p.peek("sfx_left", 0) != 8 {
			t.Fatalf("sfx: freq %02x wave %02x left %d", p.m.ram[0xd40f], p.m.ram[0xd412], p.peek("sfx_left", 0))
		}
		if (p.m.ram[0xd411] == 0x08) != switches {
			t.Fatal("ACMELIB_SFX_PULSE3")
		}
		p.call("sound_tick", 0, 0, 0)
		if p.m.ram[0xd40f] != 0x16 {
			t.Fatalf("sound_tick: the pitch slides, %02x", p.m.ram[0xd40f])
		}
		for i := 0; i < 7; i++ {
			p.call("sound_tick", 0, 0, 0)
		}
		if p.m.ram[0xd412] != 0x20 {
			t.Fatalf("the effect ends with the gate off, %02x", p.m.ram[0xd412])
		}
		if switches {
			p.poke("music_pref", 0, 1)
			p.call("music_start", 0, 0, 0)
		} else {
			p.call("music_toggle", 0, 0, 0)
		}
		if p.peek("music_on", 0) != 1 {
			t.Fatal("music on")
		}
	})
}

func TestIRQ(t *testing.T) {
	each(t, func(t *testing.T, p *prog, switches bool) {
		p.call("irq_init", 0, 0, 0)
		first, line := p.addr("irq_bottom"), byte(250)
		if switches {
			first, line = p.addr("irq_top"), 50
		}
		if p.m.LoadAddress(0x314) != first || p.m.ram[0xd012] != line {
			t.Fatalf("irq_init: vector $%04x line %d", p.m.LoadAddress(0x314), p.m.ram[0xd012])
		}
		p.poke("frame_count", 0, 0xff)
		p.call("irq_bottom", 0, 0, 0)
		if p.peek("frame_flag", 0) != 1 || p.peek("frame_count", 0) != 0 {
			t.Fatal("irq_bottom: the frame tick")
		}
		if (p.peek("frame_count", 1) == 1) == switches {
			t.Fatal("ACMELIB_FRAME8: the high byte")
		}
		if switches && (p.peek("hook_pre", 0) != 1 || p.peek("hook_post", 0) != 1) {
			t.Fatal("the irq_bottom hooks")
		}
	})
}

func TestUCI(t *testing.T) {
	each(t, func(t *testing.T, p *prog, switches bool) {
		p.call("net_here", 0, 0, 0)
		if !p.c.Reg.Carry {
			t.Fatal("net_here without the Command Interface")
		}
		p.m.uciID = 0xc9
		p.call("net_here", 0, 0, 0)
		if p.c.Reg.Carry {
			t.Fatal("net_here with the Command Interface")
		}
	})
}
