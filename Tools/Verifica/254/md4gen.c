/*
 * md4gen.c - the REAL MD4 functions of the renderer of Quake III (issue #251).
 *
 * build-md4.sh compiles renderer/tr_model.c (RE_RegisterModel, R_LoadMD4, R_ModelBounds, R_LerpTag) and
 * renderer/tr_animation.c (R_AddAnimSurfaces, RB_SurfaceAnim) as they are, with game/q_math.c and q_shared.c; the rest
 * of the renderer is the stubs of this file. The commands of a text file:
 *   load <model>                                              RE_RegisterModel: what was loaded and the draw surfaces
 *   skin <surface> <frame> <oldframe> <backlerp bits> <base>  RB_SurfaceAnim of the last model loaded, on a tess that
 *                                                             already has <base> vertexes and <base> indexes
 * For skin: the numbers of vertexes and indexes of tess and the FNV-1a of positions, normals, texture coordinates and
 * indexes that the call wrote (floats as their bits).
 *
 * Licensed under the GNU General Public License, version 2 or later (it includes code of the Quake III Arena GPL
 * Source Code, id Software).
 */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <stdarg.h>

#include "tr_local.h"

glconfig_t glConfig;
shaderCommands_t tess;
trGlobals_t tr;
backEndState_t backEnd;
refimport_t ri;

static const char *g_folder;
static shader_t g_shaders[64];
static int g_numShaders = 1;

static void *ri_hunk(int n, ha_pref p) { return calloc(1, n); }
static void ri_printf(int level, const char *fmt, ...) {}
static void ri_error(int level, const char *fmt, ...) {
	va_list args;
	va_start(args, fmt);
	vfprintf(stderr, fmt, args);
	va_end(args);
	exit(2);
}
static int ri_read(const char *name, void **buffer) {
	char path[1024];
	FILE *file;
	long length;
	sprintf(path, "%s/%s", g_folder, name);
	*buffer = NULL;
	file = fopen(path, "rb");
	if (!file) return -1;
	fseek(file, 0, SEEK_END);
	length = ftell(file);
	fseek(file, 0, SEEK_SET);
	*buffer = calloc(1, length + 1);
	if (fread(*buffer, 1, length, file) != (size_t)length) exit(3);
	fclose(file);
	return (int)length;
}
static void ri_free(void *buffer) { free(buffer); }
void Com_Error(int level, const char *fmt, ...) { va_list a; va_start(a, fmt); vfprintf(stderr, fmt, a); va_end(a); exit(2); }
void Com_Printf(const char *fmt, ...) {}
void Com_Memset(void *dest, const int val, const size_t count) { memset(dest, val, count); }
void Com_Memcpy(void *dest, const void *src, const size_t count) { memcpy(dest, src, count); }
void R_SyncRenderThread(void) {}
void R_Init(void) {}
void R_ClearFlares(void) {}
void RE_ClearScene(void) {}
void RE_StretchPic(float x, float y, float w, float h, float s1, float t1, float s2, float t2, qhandle_t hShader) {}
void RB_CheckOverflow(int verts, int indexes) {}
shader_t *R_FindShader(const char *name, int lightmapIndex, qboolean mipRawImage) {
	int i;
	for (i = 1; i < g_numShaders; i++)
		if (!strcmp(g_shaders[i].name, name)) return &g_shaders[i];
	strcpy(g_shaders[g_numShaders].name, name);
	g_shaders[g_numShaders].index = g_numShaders;
	return &g_shaders[g_numShaders++];
}
shader_t *R_GetShaderByHandle(qhandle_t handle) { return &g_shaders[handle]; }
void R_AddDrawSurf(surfaceType_t *surface, shader_t *shader, int fogIndex, int dlightMap) {
	printf("drawsurf %s %s fog %d dlight %d\n", ((md4Surface_t *)surface)->name, shader->name, fogIndex, dlightMap);
}

static unsigned bits(float f) { union { float f; unsigned u; } c; c.f = f; return c.u; }
static unsigned fnv_u32(unsigned h, unsigned v) {
	int i;
	for (i = 0; i < 4; i++) h = (h ^ ((v >> (8 * i)) & 255)) * 16777619u;
	return h;
}

static model_t *load(const char *name) {
	model_t *model;
	md4LOD_t *lod;
	md4Surface_t *surface;
	vec3_t mins, maxs;
	orientation_t tag;
	trRefEntity_t entity;
	qhandle_t handle = RE_RegisterModel(name);
	int i, j;
	if (!handle) {
		printf("load %s failed\n", name);
		return NULL;
	}
	model = R_GetModelByHandle(handle);
	printf("load %s frames %d bones %d lods %d\n", name, model->md4->numFrames, model->md4->numBones, model->md4->numLODs);
	lod = (md4LOD_t *)((byte *)model->md4 + model->md4->ofsLODs);
	for (i = 0; i < model->md4->numLODs; i++) {
		surface = (md4Surface_t *)((byte *)lod + lod->ofsSurfaces);
		for (j = 0; j < lod->numSurfaces; j++) {
			printf("surface %d %d %s %s verts %d triangles %d\n", i, j, surface->name, surface->shader, surface->numVerts,
				surface->numTriangles);
			surface = (md4Surface_t *)((byte *)surface + surface->ofsEnd);
		}
		lod = (md4LOD_t *)((byte *)lod + lod->ofsEnd);
	}
	R_ModelBounds(handle, mins, maxs);
	printf("bounds %08x %08x %08x %08x %08x %08x\n", bits(mins[0]), bits(mins[1]), bits(mins[2]), bits(maxs[0]),
		bits(maxs[1]), bits(maxs[2]));
	printf("tag %d\n", R_LerpTag(&tag, handle, 0, 0, 0.5f, "tag_weapon"));
	memset(&entity, 0, sizeof(entity));
	tr.currentModel = model;
	R_AddAnimSurfaces(&entity);
	return model;
}

static void skin(model_t *model, int index, int frame, int oldFrame, unsigned backLerp, int base) {
	static trRefEntity_t entity;
	md4LOD_t *lod = (md4LOD_t *)((byte *)model->md4 + model->md4->ofsLODs);
	md4Surface_t *surface = (md4Surface_t *)((byte *)lod + lod->ofsSurfaces);
	union { unsigned u; float f; } lerp;
	unsigned xyz = 2166136261u, normal = 2166136261u, st = 2166136261u, indexes = 2166136261u;
	int i, k;
	for (i = 0; i < index; i++) surface = (md4Surface_t *)((byte *)surface + surface->ofsEnd);
	lerp.u = backLerp;
	memset(&entity, 0, sizeof(entity));
	entity.e.frame = frame;
	entity.e.oldframe = oldFrame;
	entity.e.backlerp = lerp.f;
	backEnd.currentEntity = &entity;
	memset(&tess, 0, sizeof(tess));
	tess.numVertexes = base;
	tess.numIndexes = base;
	RB_SurfaceAnim(surface);
	for (i = base; i < tess.numVertexes; i++) {
		for (k = 0; k < 3; k++) {
			xyz = fnv_u32(xyz, bits(tess.xyz[i][k]));
			normal = fnv_u32(normal, bits(tess.normal[i][k]));
		}
		for (k = 0; k < 2; k++) st = fnv_u32(st, bits(tess.texCoords[i][0][k]));
	}
	for (i = base; i < tess.numIndexes; i++) indexes = fnv_u32(indexes, (unsigned)tess.indexes[i]);
	printf("skin %d %d %d %08x %d -> %d %d %08x %08x %08x %08x\n", index, frame, oldFrame, backLerp, base,
		tess.numVertexes, tess.numIndexes, xyz, normal, st, indexes);
}

int main(int argc, char **argv) {
	char line[256], name[128];
	model_t *model = NULL;
	FILE *cases = fopen(argv[1], "r");
	int surface, frame, oldFrame, base;
	unsigned backLerp;
	g_folder = argv[2];
	ri.Hunk_Alloc = ri_hunk;
	ri.Printf = ri_printf;
	ri.Error = ri_error;
	ri.FS_ReadFile = ri_read;
	ri.FS_FreeFile = ri_free;
	R_ModelInit();
	while (fgets(line, sizeof(line), cases)) {
		if (sscanf(line, "load %127s", name) == 1) {
			model = load(name);
		} else if (sscanf(line, "skin %d %d %d %x %d", &surface, &frame, &oldFrame, &backLerp, &base) == 5 && model) {
			skin(model, surface, frame, oldFrame, backLerp, base);
		}
	}
	return 0;
}
