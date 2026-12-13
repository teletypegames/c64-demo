package acmegen

import (
	"fmt"
	"strings"
	"testing"
)

func TestRows(t *testing.T) {
	var b strings.Builder
	Rows{PerRow: 3}.Write(&b, []byte{1, 2, 0xab, 4})
	want := "        !byte $01,$02,$ab\n        !byte $04\n"
	if b.String() != want {
		t.Fatalf("got %q, want %q", b.String(), want)
	}
	b.Reset()
	Rows{Indent: "    ", Format: "%d", Sep: ", "}.Write(&b, []byte{7, 8})
	if b.String() != "    !byte 7, 8\n" {
		t.Fatalf("got %q", b.String())
	}
}

func TestGroups(t *testing.T) {
	for _, c := range [][3]int{{0, 5, 0}, {1, 5, 1}, {5, 5, 1}, {6, 5, 2}} {
		if g := Groups(c[0], c[1]); g != c[2] {
			t.Errorf("Groups(%d, %d) = %d, want %d", c[0], c[1], g, c[2])
		}
	}
}

func TestHashes(t *testing.T) {
	if FNV32a("") != 2166136261 || FNV32aBytes() != 2166136261 {
		t.Fatal("the empty hash is the offset basis")
	}
	if FNV32a("hexium-g0") != FNV32aBytes([]byte("hexium-"), []byte("g0")) {
		t.Fatal("the two hashes differ")
	}
}

func TestLetters(t *testing.T) {
	if w := Letters(0, Lower, 4); w != "aaaa" {
		t.Fatal(w)
	}
	if w := Letters(27, Upper, 2); w != "BB" {
		t.Fatal(w)
	}
}

func TestUnique(t *testing.T) {
	words := []string{"a", "a", "b", "a", "c"}
	got := Unique(3, func(i int) string { return words[i] })
	if fmt.Sprint(got) != "[a b c]" {
		t.Fatal(got)
	}
}
