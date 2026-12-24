/*
 * lightgen.c - the REAL R_LightForPoint of the renderer of Quake III (issue #254, the light of the grid at a point).
 *
 * build-light.sh compiles renderer/tr_light.c and renderer/tr_curve.c of Quake III as they are, with game/q_math.c
 * and game/q_shared.c, and this file, which includes renderer/tr_bsp.c: the world is loaded by the real
 * R_LoadEntities (the gridsize of the worldspawn), R_LoadSubmodels (the bounds of the world) and R_LoadLightGrid
 * (with R_ColorShiftLightingBytes: r_mapOverBrightBits 2, tr.overbrightBits 1, the defaults). tr.sinTable is made as
 * R_Init makes it, at the default precision of the x87 (sin of a double); then every operation is rounded to the 24
 * bits of a float (_control87(PC_24)), as SSE and the Delphi port do. r_ambientScale 0.6 and r_directedScale 1, the
 * defaults of tr_init.c.
 *
 *     lightgen gen <map.bsp>            writes the cases: points on the grid of the world and between its cells,
 *                                       below its corner (the clamp), floats as the 8 hex digits of their bits; a
 *                                       point whose eight samples would read past the light grid lump is left out
 *                                       (the C reads what follows the lump there)
 *     lightgen run <map.bsp> <cases>    runs R_LightForPoint for every case
 *
 * A case: "point <x> <y> <z>". Output of run, per case: "case <n> <answer> <ambient x y z> <directed x y z>
 * <lightDir x y z>" as hex bits.
 *
 * Licensed under the GNU General Public License, version 2 or later (it includes code of the Quake III Arena GPL
 * Source Code, id Software).
 */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <stdarg.h>
#include <float.h>
#include <math.h>

#include "tr_local.h"

/* the stubs the renderer files need */
glconfig_t glConfig;
trGlobals_t tr;
refimport_t ri;
backEndState_t backEnd;

#define CV(name) static cvar_t cv_##name; cvar_t *name = &cv_##name
CV(r_subdivisions); CV(r_mapOverBrightBits); CV(r_vertexLight); CV(r_fullbright); CV(r_singleShader);
CV(r_lightmap); CV(r_ambientScale); CV(r_directedScale); CV(r_debugLight);

static void *ri_malloc(int n) { return calloc(1, n); }
static void ri_free(void *p) { free(p); }
static void *ri_hunk(int n, ha_pref p) { return calloc(1, n); }
static void ri_printf(int level, const char *fmt, ...) {}
static void ri_error(int level, const char *fmt, ...) {
	va_list a;
	va_start(a, fmt);
	vfprintf(stderr, fmt, a);
	va_end(a);
	exit(2);
}
void Com_Error(int level, const char *fmt, ...) { va_list a; va_start(a, fmt); vfprintf(stderr, fmt, a); va_end(a); exit(2); }
void Com_Printf(const char *fmt, ...) {}
void Com_Memset(void *dest, const int val, const size_t count) { memset(dest, val, count); }
void Com_Memcpy(void *dest, const void *src, const size_t count) { memcpy(dest, src, count); }
void R_SyncRenderThread(void) {}
image_t *R_CreateImage(const char *name, const byte *pic, int width, int height, qboolean mipmap, qboolean allowPicmip,
	int glWrapClampMode) { return NULL; }
void R_RemapShader(const char *oldShader, const char *newShader, const char *timeOffset) {}
model_t *R_AllocModel(void) { return calloc(1, sizeof(model_t)); }
/* the assembler of win_shared.c; only R_SetupEntityLighting calls it, not R_LightForPoint */
long myftol(float f) { return (long)f; }
shader_t *R_FindShader(const char *name, int lightmapIndex, qboolean mipRawImage) { return tr.defaultShader; }

#include "tr_bsp.c"

static unsigned bits(float f) { union { float f; unsigned u; } c; c.f = f; return c.u; }
static float unbits(unsigned u) { union { float f; unsigned u; } c; c.u = u; return c.f; }
static int g_gridLength;

static void load_map(const char *path) {
	FILE *f = fopen(path, "rb");
	long size;
	dheader_t *header;
	if (!f) { fprintf(stderr, "no file %s\n", path); exit(1); }
	fseek(f, 0, SEEK_END); size = ftell(f); fseek(f, 0, SEEK_SET);
	fileBase = malloc(size);
	fread(fileBase, 1, size, f);
	fclose(f);
	header = (dheader_t *)fileBase;
	R_LoadEntities(&header->lumps[LUMP_ENTITIES]);
	R_LoadSubmodels(&header->lumps[LUMP_MODELS]);
	R_LoadLightGrid(&header->lumps[LUMP_LIGHTGRID]);
	g_gridLength = header->lumps[LUMP_LIGHTGRID].filelen;
	tr.world = &s_worldData;
}

/* the furthest byte the samples of a point read (the same arithmetic as R_SetupEntityLightingGrid) */
static int reaches_past_the_lump(const vec3_t point) {
	int pos[3], i, offset;
	for (i = 0; i < 3; i++) {
		float v = (point[i] - tr.world->lightGridOrigin[i]) * tr.world->lightGridInverseSize[i];
		pos[i] = floor(v);
		if (pos[i] < 0) pos[i] = 0;
		else if (pos[i] >= tr.world->lightGridBounds[i] - 1) pos[i] = tr.world->lightGridBounds[i] - 1;
	}
	offset = 8 * (pos[0] + 1) + 8 * tr.world->lightGridBounds[0] * (pos[1] + 1) +
		8 * tr.world->lightGridBounds[0] * tr.world->lightGridBounds[1] * (pos[2] + 1);
	return offset + 8 > g_gridLength;
}

static void print_point(float x, float y, float z) {
	vec3_t p;
	p[0] = x; p[1] = y; p[2] = z;
	if (reaches_past_the_lump(p)) return;
	printf("point %08x %08x %08x\n", bits(x), bits(y), bits(z));
}

static void generate(void) {
	int i, j, k;
	world_t *w = tr.world;
	if (!w->lightGridData) { fprintf(stderr, "no light grid\n"); exit(1); }
	/* the cells of the grid and points between them: every 2nd cell on x and y, every one on z */
	for (k = 0; k < w->lightGridBounds[2] - 1; k += 1) {
		for (j = 0; j < w->lightGridBounds[1] - 1; j += 2) {
			for (i = 0; i < w->lightGridBounds[0] - 1; i += 2) {
				float x = w->lightGridOrigin[0] + i * w->lightGridSize[0];
				float y = w->lightGridOrigin[1] + j * w->lightGridSize[1];
				float z = w->lightGridOrigin[2] + k * w->lightGridSize[2];
				if ((i + j + k) % 4 == 0) {
					print_point(x, y, z);
				} else {
					/* a point inside the cell: fractions of 1/8, 3/8, 5/8 and some that are not binary */
					print_point(x + w->lightGridSize[0] * (float)((i % 7) + 1) / 8.0f,
						y + w->lightGridSize[1] * (float)((j % 5) + 1) / 7.0f,
						z + w->lightGridSize[2] * (float)((k % 3) + 1) / 3.0f);
				}
			}
		}
	}
	/* below the corner of the grid: pos is clamped to 0 and the fraction is that of the point */
	print_point(w->lightGridOrigin[0] - 10, w->lightGridOrigin[1] - 100, w->lightGridOrigin[2] - 33.5f);
	print_point(w->lightGridOrigin[0] - 1000, w->lightGridOrigin[1] + 70, w->lightGridOrigin[2] + 20);
	/* on the last cell of the first two axes (pos clamped to bounds - 1, the samples go on into the next row) */
	print_point(w->lightGridOrigin[0] + (w->lightGridBounds[0] - 1) * w->lightGridSize[0] + 17,
		w->lightGridOrigin[1] + 64, w->lightGridOrigin[2] + 64);
	print_point(w->lightGridOrigin[0] + 64, w->lightGridOrigin[1] + (w->lightGridBounds[1] - 1) * w->lightGridSize[1] + 5,
		w->lightGridOrigin[2] + 64);
}

static void run(const char *casesPath) {
	FILE *cases = fopen(casesPath, "r");
	static char line[1024];
	int number = 0;
	if (!cases) { fprintf(stderr, "no cases %s\n", casesPath); exit(1); }
	while (fgets(line, sizeof(line), cases)) {
		unsigned u[3];
		vec3_t point, ambient, directed, dir;
		int answer, j;
		if (sscanf(line, "point %x %x %x", &u[0], &u[1], &u[2]) < 3) continue;
		for (j = 0; j < 3; j++) point[j] = unbits(u[j]);
		VectorClear(ambient); VectorClear(directed); VectorClear(dir);
		answer = R_LightForPoint(point, ambient, directed, dir);
		printf("case %d %d %08x %08x %08x %08x %08x %08x %08x %08x %08x\n", number, answer, bits(ambient[0]),
			bits(ambient[1]), bits(ambient[2]), bits(directed[0]), bits(directed[1]), bits(directed[2]), bits(dir[0]),
			bits(dir[1]), bits(dir[2]));
		number++;
	}
	fclose(cases);
}

int main(int argc, char **argv) {
	int i;
	ri.Printf = ri_printf;
	ri.Error = (void (*)(int, const char *, ...))ri_error;
	ri.Malloc = ri_malloc;
	ri.Free = ri_free;
	ri.Hunk_Alloc = ri_hunk;
	/* the defaults of the cvars of tr_init.c */
	r_subdivisions->value = 4; r_subdivisions->integer = 4;
	r_mapOverBrightBits->integer = 2; tr.overbrightBits = 1;
	r_ambientScale->value = 0.6f;
	r_directedScale->value = 1;
	/* R_Init: the table of the sine, with the M_PI of q_shared.h (a float: math.h may have given a double one) and
	   sin of a double; every float step is stored, as SSE does */
	for (i = 0; i < FUNCTABLE_SIZE; i++) {
		volatile float degrees, radians;
		degrees = i * 360.0f;
		degrees = degrees / ((float)(FUNCTABLE_SIZE - 1));
		radians = degrees * 3.14159265358979323846f;
		radians = radians / 180.0f;
		tr.sinTable[i] = (float)sin((double)radians);
	}
	/* every operation of the x87 rounded to the 24 bits of a float: see build-marks.sh */
	_control87(PC_24, MCW_PC);
	if (argc < 3) { fprintf(stderr, "lightgen gen <map.bsp> | run <map.bsp> <cases.txt>\n"); return 1; }
	load_map(argv[2]);
	if (!strcmp(argv[1], "gen")) {
		generate();
	} else if (argc > 3) {
		run(argv[3]);
	} else {
		return 1;
	}
	return 0;
}
