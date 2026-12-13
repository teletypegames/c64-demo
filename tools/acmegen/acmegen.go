// Package acmegen holds what the Go generators of the TTG ACME games share: writing
// data as ACME source, and four-letter passwords from a hash.
package acmegen

import (
	"fmt"
	"hash/fnv"
	"strings"
)

// Rows formats the bytes of an ACME !byte table.
type Rows struct {
	// PerRow is the number of bytes on a line (16 when 0).
	PerRow int
	// Indent comes before "!byte" (eight spaces when empty).
	Indent string
	// Format prints one byte ("$%02x" when empty).
	Format string
	// Sep joins the bytes of a line ("," when empty).
	Sep string
}

// Write appends data to b as !byte lines.
func (r Rows) Write(b *strings.Builder, data []byte) {
	per, indent, format, sep := r.PerRow, r.Indent, r.Format, r.Sep
	if per <= 0 {
		per = 16
	}
	if indent == "" {
		indent = "        "
	}
	if format == "" {
		format = "$%02x"
	}
	if sep == "" {
		sep = ","
	}
	for i := 0; i < len(data); i += per {
		end := min(i+per, len(data))
		parts := make([]string, 0, end-i)
		for _, v := range data[i:end] {
			parts = append(parts, fmt.Sprintf(format, v))
		}
		fmt.Fprintf(b, "%s!byte %s\n", indent, strings.Join(parts, sep))
	}
}

// Groups is the number of groups of size that n items make, the last one maybe short.
func Groups(n, size int) int { return (n + size - 1) / size }

// FNV32a is the 32-bit FNV-1a hash of s.
func FNV32a(s string) uint32 {
	h := fnv.New32a()
	h.Write([]byte(s))
	return h.Sum32()
}

// FNV32aBytes is the 32-bit FNV-1a hash of the byte slices one after the other.
func FNV32aBytes(parts ...[]byte) uint32 {
	h := uint32(2166136261)
	for _, p := range parts {
		for _, c := range p {
			h = (h ^ uint32(c)) * 16777619
		}
	}
	return h
}

// Letters spells h with n letters of alphabet, the lowest digit first (base len(alphabet)).
func Letters(h uint32, alphabet string, n int) string {
	out := make([]byte, n)
	base := uint32(len(alphabet))
	for i := range out {
		out[i] = alphabet[h%base]
		h /= base
	}
	return string(out)
}

// Lower and Upper are the alphabets of a..z and A..Z.
const (
	Lower = "abcdefghijklmnopqrstuvwxyz"
	Upper = "ABCDEFGHIJKLMNOPQRSTUVWXYZ"
)

// Unique collects n different words from word(0), word(1), ..., skipping repeats.
func Unique(n int, word func(i int) string) []string {
	out := make([]string, 0, n)
	seen := map[string]bool{}
	for i := 0; len(out) < n; i++ {
		w := word(i)
		if !seen[w] {
			seen[w] = true
			out = append(out, w)
		}
	}
	return out
}
