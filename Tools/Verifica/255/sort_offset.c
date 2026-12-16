/* Issue #255 (Doom 3, phase 8, frontend): an independent oracle for the sort of the draw surfaces.
   Written for the repository (no code of Doom 3): it only repeats, in C floats, the rule that tr_light.cpp
   (R_AddDrawSurf) states in words: sort = material sort + tr.sortOffset, then tr.sortOffset += 0.000001f.
   Prints, for the material sorts 0, 2 and 10, the bits of the first 2000 sorts, one per line:
   "<material sort> <index> <hex of the float>". Build with bcc32c (x87, 32 bit) or gcc:
     bcc32c -O2 sort_offset.c -o sort_offset.exe && sort_offset.exe > Tests\Data\D3Render\sort_offset.golden.txt */
#include <stdio.h>
#include <string.h>

static unsigned int bits(float value) {
	unsigned int result;
	memcpy(&result, &value, sizeof(result));
	return result;
}

int main(void) {
	static const float sorts[3] = { 0.0f, 2.0f, 10.0f };
	int s, i;
	for (s = 0; s < 3; s++) {
		volatile float offset = 0.0f;
		for (i = 0; i < 2000; i++) {
			volatile float sort = sorts[s] + offset;
			printf("%g %d %08x\n", sorts[s], i, bits(sort));
			offset += 0.000001f;
		}
	}
	return 0;
}
