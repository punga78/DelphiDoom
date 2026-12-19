/*
 * marksgen.c - the REAL R_MarkFragments of the renderer of Quake III (issue #254, the marks on the walls).
 *
 * build-marks.sh compiles renderer/tr_marks.c and renderer/tr_curve.c of Quake III as they are, with game/q_math.c
 * and game/q_shared.c, and this file, which includes renderer/tr_bsp.c: the world is loaded by the real
 * R_LoadShaders, R_LoadPlanes, R_LoadSurfaces (ParseFace, ParseMesh, ParseTriSurf, ParseFlare, R_StitchAllPatches,
 * R_FixSharedVertexLodError, R_MovePatchSurfacesToHunk), R_LoadMarksurfaces and R_LoadNodesAndLeafs.
 *
 * The shaders are not the ones of the game: R_FindShader gives the shader k of the file (k = the first shader of
 * the lump with that name) the flags SURF_NOIMPACT when k % 5 == 1, SURF_NOMARKS when k % 5 == 4 and CONTENTS_FOG
 * when k % 7 == 4 (the Delphi test makes the same ones); tr.defaultShader has no flags.
 *
 *     marksgen gen <map.bsp>            writes the cases (impact marks as CG_ImpactMark builds them, on the faces and
 *                                       on the grids of the map, and the edge cases), floats as the 8 hex digits of
 *                                       their bits
 *     marksgen run <map.bsp> <cases>    runs R_MarkFragments for every case
 *
 * A case: "mark <maxPoints> <maxFragments> <numPoints> <projection x y z> <points ...>".
 * Output of run, per case: "case <n> <fragments> <points> <fnv of the point buffer>" then, per fragment,
 * "f <firstPoint> <numPoints> <fnv of its points>".
 *
 * Licensed under the GNU General Public License, version 2 or later (it includes code of the Quake III Arena GPL
 * Source Code, id Software).
 */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <stdarg.h>
#include <float.h>

#include "tr_local.h"

/* the stubs the renderer files need */
glconfig_t glConfig;
trGlobals_t tr;
refimport_t ri;

#define CV(name) static cvar_t cv_##name; cvar_t *name = &cv_##name
CV(r_subdivisions); CV(r_mapOverBrightBits); CV(r_vertexLight); CV(r_fullbright); CV(r_singleShader);
CV(r_lightmap);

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
model_t *R_AllocModel(void) { return NULL; }

/* the made up shaders: one per shader of the lump, found by name */
static shader_t *g_shaders;
static int g_numShaders;
static dshader_t *g_lumpShaders;
static shader_t g_default;

shader_t *R_FindShader(const char *name, int lightmapIndex, qboolean mipRawImage) {
	int k;
	for (k = 0; k < g_numShaders; k++) {
		if (!strcmp(name, g_lumpShaders[k].shader)) {
			return &g_shaders[k];
		}
	}
	return &g_default;
}

#include "tr_bsp.c"

static unsigned bits(float f) { union { float f; unsigned u; } c; c.f = f; return c.u; }
static float unbits(unsigned u) { union { float f; unsigned u; } c; c.u = u; return c.f; }
static unsigned fnv_u32(unsigned h, unsigned v) { int i; for (i = 0; i < 4; i++) h = (h ^ ((v >> (8 * i)) & 255)) * 16777619u; return h; }

static void load_map(const char *path) {
	FILE *f = fopen(path, "rb");
	long size;
	dheader_t *header;
	int k;
	if (!f) { fprintf(stderr, "no file %s\n", path); exit(1); }
	fseek(f, 0, SEEK_END); size = ftell(f); fseek(f, 0, SEEK_SET);
	fileBase = malloc(size);
	fread(fileBase, 1, size, f);
	fclose(f);
	header = (dheader_t *)fileBase;
	g_numShaders = header->lumps[LUMP_SHADERS].filelen / sizeof(dshader_t);
	g_lumpShaders = (dshader_t *)(fileBase + header->lumps[LUMP_SHADERS].fileofs);
	g_shaders = calloc(g_numShaders, sizeof(shader_t));
	for (k = 0; k < g_numShaders; k++) {
		int first = k, j;
		for (j = 0; j < k; j++) {
			if (!strcmp(g_lumpShaders[j].shader, g_lumpShaders[k].shader)) { first = j; break; }
		}
		if (first % 5 == 1) g_shaders[k].surfaceFlags |= SURF_NOIMPACT;
		/* (not 3: the 42 grids of oa_ctf2 have the shader 23, and would all be left out) */
		if (first % 5 == 4) g_shaders[k].surfaceFlags |= SURF_NOMARKS;
		if (first % 7 == 4) g_shaders[k].contentFlags |= CONTENTS_FOG;
	}
	tr.defaultShader = &g_default;
	R_LoadShaders(&header->lumps[LUMP_SHADERS]);
	R_LoadPlanes(&header->lumps[LUMP_PLANES]);
	R_LoadSurfaces(&header->lumps[LUMP_SURFACES], &header->lumps[LUMP_DRAWVERTS], &header->lumps[LUMP_DRAWINDEXES]);
	R_LoadMarksurfaces(&header->lumps[LUMP_LEAFSURFACES]);
	R_LoadNodesAndLeafs(&header->lumps[LUMP_NODES], &header->lumps[LUMP_LEAFS]);
	tr.world = &s_worldData;
}

/* the polygon of CG_ImpactMark (cg_marks.c), as cgame builds it */
static void print_impact(const vec3_t origin, const vec3_t dir, float orientation, float radius, int maxPoints,
	int maxFragments) {
	vec3_t axis[3], points[4], projection;
	int i;
	VectorNormalize2(dir, axis[0]);
	PerpendicularVector(axis[1], axis[0]);
	RotatePointAroundVector(axis[2], axis[0], axis[1], orientation);
	CrossProduct(axis[0], axis[2], axis[1]);
	for (i = 0; i < 3; i++) {
		points[0][i] = origin[i] - radius * axis[1][i] - radius * axis[2][i];
		points[1][i] = origin[i] + radius * axis[1][i] - radius * axis[2][i];
		points[2][i] = origin[i] + radius * axis[1][i] + radius * axis[2][i];
		points[3][i] = origin[i] - radius * axis[1][i] + radius * axis[2][i];
	}
	VectorScale(dir, -20, projection);
	printf("mark %d %d 4 %08x %08x %08x", maxPoints, maxFragments, bits(projection[0]), bits(projection[1]),
		bits(projection[2]));
	for (i = 0; i < 4; i++) printf(" %08x %08x %08x", bits(points[i][0]), bits(points[i][1]), bits(points[i][2]));
	printf("\n");
}

static void generate(void) {
	int i, n = 0;
	for (i = 0; i < s_worldData.numsurfaces; i++) {
		surfaceType_t *data = s_worldData.surfaces[i].data;
		vec3_t origin, dir;
		if (*data == SF_FACE) {
			srfSurfaceFace_t *face = (srfSurfaceFace_t *)data;
			int *indexes = (int *)((byte *)face + face->ofsIndices);
			int j;
			if (face->numIndices < 3 || i % 3 != 0) continue;
			VectorClear(origin);
			for (j = 0; j < 3; j++) VectorAdd(origin, face->points[indexes[j]], origin);
			VectorScale(origin, 1.0f / 3.0f, origin);
			VectorCopy(face->plane.normal, dir);
		} else if (*data == SF_GRID) {
			srfGridMesh_t *grid = (srfGridMesh_t *)data;
			drawVert_t *dv = &grid->verts[(grid->height / 2) * grid->width + grid->width / 2];
			VectorCopy(dv->xyz, origin);
			VectorCopy(dv->normal, dir);
		} else {
			continue;
		}
		/* the radius of a bullet, of a rocket, of the shadow of a player and a large one */
		print_impact(origin, dir, (float)((n * 37) % 360), (float)(n % 4 == 3 ? 96 : (n % 4 == 2 ? 24 : (n % 4 == 1 ? 64 : 4))),
			384, 128);
		if (*data == SF_GRID) {
			/* the triangles of a grid face the other way of the normals of its vertexes (the order of R_MarkFragments:
			   dv[0], dv[width], dv[1]): a mark along the normal takes none, so the same mark from the other side */
			VectorInverse(dir);
			print_impact(origin, dir, (float)((n * 37) % 360), (float)(n % 4 == 3 ? 96 : (n % 4 == 2 ? 24 : (n % 4 == 1 ? 64 : 4))),
				384, 128);
		}
		n++;
	}
	/* the edge cases on the first face: a radius that reaches the cap of 64 surfaces, the caps of the points and of
	   the fragments, a polygon of more than 64 points, a null projection */
	for (i = 0; i < s_worldData.numsurfaces; i++) {
		surfaceType_t *data = s_worldData.surfaces[i].data;
		if (*data == SF_FACE && ((srfSurfaceFace_t *)data)->numIndices >= 3) {
			srfSurfaceFace_t *face = (srfSurfaceFace_t *)data;
			int *indexes = (int *)((byte *)face + face->ofsIndices);
			vec3_t origin;
			int j, k;
			VectorCopy(face->points[indexes[0]], origin);
			print_impact(origin, face->plane.normal, 30, 2048, 384, 128);
			print_impact(origin, face->plane.normal, 45, 512, 384, 128);
			print_impact(origin, face->plane.normal, 45, 512, 7, 128);
			print_impact(origin, face->plane.normal, 45, 512, 384, 1);
			print_impact(origin, face->plane.normal, 45, 512, 384, 0);
			/* 70 points on a circle around the point, with the projection of the face */
			printf("mark 384 128 70 %08x %08x %08x", bits(-20 * face->plane.normal[0]), bits(-20 * face->plane.normal[1]),
				bits(-20 * face->plane.normal[2]));
			for (k = 0; k < 70; k++) {
				vec3_t p, up = { 0, 0, 1 }, side, other;
				float a = (float)k * (6.2831853f / 70.0f);
				CrossProduct(face->plane.normal, up, side);
				if (VectorNormalize(side) == 0) { side[0] = 1; side[1] = 0; side[2] = 0; }
				CrossProduct(face->plane.normal, side, other);
				for (j = 0; j < 3; j++) p[j] = origin[j] + 40 * (float)cos(a) * side[j] + 40 * (float)sin(a) * other[j];
				printf(" %08x %08x %08x", bits(p[0]), bits(p[1]), bits(p[2]));
			}
			printf("\n");
			printf("mark 384 128 3 00000000 00000000 00000000");
			for (k = 0; k < 3; k++) {
				printf(" %08x %08x %08x", bits(face->points[indexes[k]][0]), bits(face->points[indexes[k]][1]),
					bits(face->points[indexes[k]][2]));
			}
			printf("\n");
			break;
		}
	}
}

static void run(const char *casesPath) {
	FILE *cases = fopen(casesPath, "r");
	static char line[16384];
	static vec3_t points[256], pointBuffer[4096];
	static markFragment_t fragments[4096];
	int number = 0;
	if (!cases) { fprintf(stderr, "no cases %s\n", casesPath); exit(1); }
	while (fgets(line, sizeof(line), cases)) {
		int maxPoints, maxFragments, numPoints, used = 0, i, j, count, total;
		unsigned u[3], hash;
		vec3_t projection;
		char *p;
		if (sscanf(line, "mark %d %d %d %x %x %x%n", &maxPoints, &maxFragments, &numPoints, &u[0], &u[1], &u[2], &used) < 6) {
			continue;
		}
		for (j = 0; j < 3; j++) projection[j] = unbits(u[j]);
		p = line + used;
		for (i = 0; i < numPoints; i++) {
			int n = 0;
			sscanf(p, " %x %x %x%n", &u[0], &u[1], &u[2], &n);
			p += n;
			for (j = 0; j < 3; j++) points[i][j] = unbits(u[j]);
		}
		memset(pointBuffer, 0, sizeof(pointBuffer));
		memset(fragments, 0, sizeof(fragments));
		count = R_MarkFragments(numPoints, (const vec3_t *)points, projection, maxPoints, pointBuffer[0], maxFragments,
			fragments);
		total = 0;
		for (i = 0; i < count; i++) {
			if (fragments[i].firstPoint + fragments[i].numPoints > total) total = fragments[i].firstPoint + fragments[i].numPoints;
		}
		hash = 2166136261u;
		for (i = 0; i < total; i++) for (j = 0; j < 3; j++) hash = fnv_u32(hash, bits(pointBuffer[i][j]));
		printf("case %d %d %d %08x\n", number, count, total, hash);
		for (i = 0; i < count; i++) {
			unsigned h = 2166136261u;
			int k;
			for (k = 0; k < fragments[i].numPoints; k++) {
				for (j = 0; j < 3; j++) h = fnv_u32(h, bits(pointBuffer[fragments[i].firstPoint + k][j]));
			}
			printf("f %d %d %08x\n", fragments[i].firstPoint, fragments[i].numPoints, h);
		}
		number++;
	}
	fclose(cases);
}

int main(int argc, char **argv) {
	/* every operation of the x87 rounded to the 24 bits of a float: the arithmetic of SSE (and of the Delphi port,
	   which stores every partial result in a Single); see build-marks.sh */
	_control87(PC_24, MCW_PC);
	ri.Printf = ri_printf;
	ri.Error = (void (*)(int, const char *, ...))ri_error;
	ri.Malloc = ri_malloc;
	ri.Free = ri_free;
	ri.Hunk_Alloc = ri_hunk;
	/* the defaults of the cvars of tr_init.c */
	r_subdivisions->value = 4; r_subdivisions->integer = 4;
	r_mapOverBrightBits->integer = 2; tr.overbrightBits = 1;
	if (argc < 3) { fprintf(stderr, "marksgen gen <map.bsp> | run <map.bsp> <cases.txt>\n"); return 1; }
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
