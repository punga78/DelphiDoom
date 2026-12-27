/*
 * mdrgen.c - the REAL MDR functions of the renderer of ioquake3 (issue #288).
 *
 * build-mdr.sh cuts out of renderergl1/tr_model.c (R_LoadMDR, R_GetTag, R_GetAnimTag, R_LerpTag, R_ModelBounds) and
 * renderergl1/tr_animation.c (RB_MDRSurfaceAnim, MC_UnCompress) the functions by line ranges, without changing a
 * line, and compiles them with qcommon/q_shared.c and q_math.c of ioquake3 and the stubs of this file.
 *
 * There is no real .mdr file anywhere in Reference: the models are synthetic. They are built here from the lines of
 * Tests/Data/Q3Render/mdr.cases.txt by a linear congruential generator; the test of the Pascal side builds the same
 * bytes in memory (DelphiDoom.Tests.Q3Render.MdrSamples) and the "model" line of the golden has the size and the
 * FNV-1a of the bytes, so that the two builders are proved to agree. Every float of the models is a small integer
 * divided by a power of two (exact in both languages).
 *
 * Commands (one per line):
 *   model <name> seed <s> frames <f> bones <b> compressed <0|1> lods <l> tags <t> longnames <0|1>
 *   variant <name> <base> <field> <value>   a copy of model <base> with one int32 changed (see patch())
 *   load <name>                             R_LoadMDR: the model as loaded, or the reason it was refused
 *   skin <name> <lod> <surface> <frame> <oldframe> <backlerp bits> <base>
 *                                           RB_MDRSurfaceAnim on a tess that already has <base> vertexes and indexes
 *   tag <name> <start> <end> <fraction bits> <tag>
 *                                           R_LerpTag
 *   uncompress <48 hex digits>              MC_UnCompress of the 24 bytes
 *
 * Licensed under the GNU General Public License, version 2 or later (it includes code of ioquake3, which is based on
 * the Quake III Arena GPL Source Code, id Software).
 */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <stdarg.h>

#include "tr_local.h"

shaderCommands_t tess;
trGlobals_t tr;
backEndState_t backEnd;
refimport_t ri;

#include "mdr_real.inc"

/* ---------------------------------------------------------------- stubs of the rest of the engine */

static char g_warning[1024];

static void *ri_hunk(int n, ha_pref p) { return calloc(1, n > 0 ? n : 1); }
static void QDECL ri_printf(int level, const char *fmt, ...) {
	va_list args;
	if (level != PRINT_WARNING) return;
	va_start(args, fmt);
	vsnprintf(g_warning, sizeof(g_warning), fmt, args);
	va_end(args);
}
void QDECL Com_Error(int level, const char *fmt, ...) { va_list a; va_start(a, fmt); vfprintf(stderr, fmt, a); va_end(a); exit(2); }
void QDECL Com_Printf(const char *fmt, ...) {}
void RB_CheckOverflow(int verts, int indexes) { fprintf(stderr, "overflow\n"); exit(3); }
int R_IQMLerpTag(orientation_t *tag, iqmData_t *data, int startFrame, int endFrame, float frac, const char *tagName) { return 0; }

static shader_t g_shaders[256];
static int g_numShaders = 1;
shader_t *R_FindShader(const char *name, int lightmapIndex, qboolean mipRawImage) {
	int i;
	for (i = 1; i < g_numShaders; i++)
		if (!strcmp(g_shaders[i].name, name)) return &g_shaders[i];
	strcpy(g_shaders[g_numShaders].name, name);
	g_shaders[g_numShaders].index = g_numShaders;
	return &g_shaders[g_numShaders++];
}

static model_t g_model;
model_t *R_GetModelByHandle(qhandle_t index) { return &g_model; }

/* ---------------------------------------------------------------- hashes */

static unsigned bits(float f) { union { float f; unsigned u; } c; c.f = f; return c.u; }
static float frombits(unsigned u) { union { float f; unsigned u; } c; c.u = u; return c.f; }
static unsigned fnv_u32(unsigned h, unsigned v) {
	int i;
	for (i = 0; i < 4; i++) h = (h ^ ((v >> (8 * i)) & 255)) * 16777619u;
	return h;
}
static unsigned fnv_bytes(const unsigned char *p, int n) {
	unsigned h = 2166136261u;
	int i;
	for (i = 0; i < n; i++) h = (h ^ p[i]) * 16777619u;
	return h;
}

/* ---------------------------------------------------------------- the builder of the synthetic models */

static unsigned long long g_seed;
static int next(int count) {
	g_seed = (g_seed * 1103515245ull + 12345ull) % 2147483648ull;
	return (int)((g_seed >> 8) % (unsigned long long)count);
}
/* a value (k - 10000) / 2^shift with k in [0, 20000]: exact as a float */
static float value(int shift) { return (float)(next(20001) - 10000) / (float)(1 << shift); }

typedef struct {
	char name[64];
	unsigned char *data;
	int size;
} sample_t;

static sample_t g_samples[64];
static int g_numSamples;

static unsigned char g_buffer[1 << 20];
static int g_pos;

static void put_int(int v) { memcpy(g_buffer + g_pos, &v, 4); g_pos += 4; }
static void put_float(float v) { memcpy(g_buffer + g_pos, &v, 4); g_pos += 4; }
static void put_ushort(unsigned short v) { memcpy(g_buffer + g_pos, &v, 2); g_pos += 2; }
static void put_int_at(int at, int v) { memcpy(g_buffer + at, &v, 4); }
/* a name field of <size> bytes; <fill> writes the whole field with letters and no NUL */
static void put_name(const char *text, int size, int fill) {
	int i;
	memset(g_buffer + g_pos, 0, size);
	if (fill)
		for (i = 0; i < size; i++) g_buffer[g_pos + i] = (unsigned char)('A' + i % 26);
	else
		memcpy(g_buffer + g_pos, text, strlen(text));
	g_pos += size;
}

static sample_t *find(const char *name) {
	int i;
	for (i = 0; i < g_numSamples; i++)
		if (!strcmp(g_samples[i].name, name)) return &g_samples[i];
	return NULL;
}

static void build(const char *name, int seed, int frames, int bones, int compressed, int lods, int tags, int longNames) {
	int f, b, k, l, s, v, w, t, numSurfaces, verts, triangles, weights, lodStart, surfaceStart, maxWeights;
	char text[64];
	sample_t *sample = &g_samples[g_numSamples++];
	g_seed = (unsigned long long)seed;
	g_pos = 0;
	maxWeights = bones < 3 ? bones : 3;
	if (maxWeights < 1) maxWeights = 1;
	put_int(MDR_IDENT);
	put_int(MDR_VERSION);
	put_name(name, 64, 0);
	put_int(frames);
	put_int(bones);
	put_int(0);	/* ofsFrames, below */
	put_int(lods);
	put_int(0);	/* ofsLODs */
	put_int(tags);
	put_int(0);	/* ofsTags */
	put_int(0);	/* ofsEnd */
	put_int_at(80, compressed ? -g_pos : g_pos);
	for (f = 0; f < frames; f++) {
		for (k = 0; k < 3; k++) put_float(-(float)next(4096) / 16.0f);
		for (k = 0; k < 3; k++) put_float((float)next(4096) / 16.0f);
		for (k = 0; k < 3; k++) put_float(value(6));
		put_float((float)next(8192) / 8.0f);
		if (compressed) {
			for (b = 0; b < bones; b++)
				for (k = 0; k < 12; k++) put_ushort((unsigned short)next(65536));
		} else {
			sprintf(text, "frame%d", f);
			put_name(text, 16, longNames && f == 0);
			for (b = 0; b < bones; b++)
				for (k = 0; k < 12; k++) put_float(value(k % 4 == 3 ? 6 : 13));
		}
	}
	put_int_at(88, g_pos);
	for (l = 0; l < lods; l++) {
		lodStart = g_pos;
		numSurfaces = l == 0 ? 2 : 1;
		put_int(numSurfaces);
		put_int(12);
		put_int(0);	/* ofsEnd */
		for (s = 0; s < numSurfaces; s++) {
			surfaceStart = g_pos;
			verts = 6 - l + s;
			triangles = verts - 2;
			put_int(0);
			sprintf(text, "Surf_L%d_S%d_%s", l, s, name);
			put_name(text, 64, longNames && l == 0 && s == 0);
			sprintf(text, "models/mdr/%s/s%d_%d", name, l, s);
			put_name(text, 64, 0);
			put_int(0);	/* shaderIndex */
			put_int(-surfaceStart);	/* ofsHeader */
			put_int(verts);
			put_int(168 + 8);	/* ofsVerts: after the two bone references */
			put_int(triangles);
			put_int(0);	/* ofsTriangles */
			put_int(2);	/* numBoneReferences */
			put_int(168);	/* ofsBoneReferences */
			put_int(0);	/* ofsEnd */
			put_int(0);
			put_int(bones - 1);
			for (v = 0; v < verts; v++) {
				for (k = 0; k < 3; k++) put_float(value(13));
				for (k = 0; k < 2; k++) put_float(value(12));
				weights = 1 + v % maxWeights;
				put_int(weights);
				for (w = 0; w < weights; w++) {
					put_int(bones > 0 ? (v + w + s) % bones : 0);
					put_float((float)next(16384) / 16384.0f);
					for (k = 0; k < 3; k++) put_float(value(6));
				}
			}
			put_int_at(surfaceStart + 152, g_pos - surfaceStart);
			for (t = 0; t < triangles; t++) {
				put_int(0);
				put_int(t + 1);
				put_int(t + 2);
			}
			put_int_at(surfaceStart + 164, g_pos - surfaceStart);
		}
		put_int_at(lodStart + 8, g_pos - lodStart);
	}
	put_int_at(96, g_pos);
	for (t = 0; t < tags; t++) {
		put_int(bones > 0 ? t % bones : 0);
		sprintf(text, "tag_%c", 'a' + t % 2);
		put_name(text, 32, longNames && t == tags - 1);
	}
	put_int_at(100, g_pos);
	strcpy(sample->name, name);
	sample->size = g_pos;
	sample->data = malloc(g_pos);
	memcpy(sample->data, g_buffer, g_pos);
}

/* the offset of a field of the copy: header fields, or the first surface / first vertex of the first level */
static int field_offset(const unsigned char *data, const char *field) {
	int lod, surface;
	if (!strcmp(field, "version")) return 4;
	if (!strcmp(field, "numFrames")) return 72;
	if (!strcmp(field, "numBones")) return 76;
	if (!strcmp(field, "numLODs")) return 84;
	if (!strcmp(field, "numTags")) return 92;
	if (!strcmp(field, "ofsEnd")) return 100;
	memcpy(&lod, data + 88, 4);
	surface = lod + 12;
	if (!strcmp(field, "surface.numVerts")) return surface + 140;
	if (!strcmp(field, "surface.numTriangles")) return surface + 148;
	if (!strcmp(field, "vertex.numWeights")) return surface + 168 + 8 + 20;
	fprintf(stderr, "bad field %s\n", field);
	exit(4);
}

static void variant(const char *name, const char *base, const char *field, int number) {
	sample_t *from = find(base), *sample = &g_samples[g_numSamples++];
	int at, old;
	strcpy(sample->name, name);
	sample->size = from->size;
	sample->data = malloc(from->size);
	memcpy(sample->data, from->data, from->size);
	if (!strcmp(field, "ofsEndPlus")) {
		memcpy(&old, sample->data + 100, 4);
		old += number;
		memcpy(sample->data + 100, &old, 4);
		return;
	}
	at = field_offset(sample->data, field);
	memcpy(sample->data + at, &number, 4);
}

/* ---------------------------------------------------------------- the commands */

static const char *reason(void) {
	if (strstr(g_warning, "wrong version")) return "version";
	if (strstr(g_warning, "Wrong filesize")) return "filesize";
	if (strstr(g_warning, "broken structure")) return "structure";
	if (strstr(g_warning, "no frames")) return "noframes";
	if (strstr(g_warning, "verts")) return "vertexes";
	if (strstr(g_warning, "triangles")) return "triangles";
	return "unknown";
}

static mdrHeader_t *g_loaded[64];

static void load(const char *name) {
	sample_t *sample = find(name);
	unsigned char *copy = malloc(sample->size);
	mdrHeader_t *mdr;
	mdrFrame_t *frame;
	mdrLOD_t *lod;
	mdrSurface_t *surface;
	mdrVertex_t *vertex;
	mdrTag_t *tag;
	int *triangle;
	int i, j, k, w, frameSize;
	unsigned data, tris;
	vec3_t mins, maxs;
	memcpy(copy, sample->data, sample->size);
	memset(&g_model, 0, sizeof(g_model));
	g_warning[0] = 0;
	if (!R_LoadMDR(&g_model, copy, sample->size, name)) {
		printf("load %s fail %s\n", name, reason());
		free(copy);
		return;
	}
	free(copy);
	mdr = (mdrHeader_t *)g_model.modelData;
	g_loaded[sample - g_samples] = mdr;
	printf("load %s ok name=%s frames %d bones %d lods %d tags %d\n", name, mdr->name, mdr->numFrames, mdr->numBones,
		g_model.numLods, mdr->numTags);
	frameSize = (int)(size_t)(&((mdrFrame_t *)0)->bones[mdr->numBones]);
	for (i = 0; i < mdr->numFrames; i++) {
		frame = (mdrFrame_t *)((byte *)mdr + mdr->ofsFrames + i * frameSize);
		data = 2166136261u;
		for (j = 0; j < mdr->numBones * 12; j++) data = fnv_u32(data, bits(((float *)frame->bones)[j]));
		printf("frame %d %08x %08x %08x %08x %08x %08x %08x %08x %08x %08x name=%s bones %08x\n", i,
			bits(frame->bounds[0][0]), bits(frame->bounds[0][1]), bits(frame->bounds[0][2]), bits(frame->bounds[1][0]),
			bits(frame->bounds[1][1]), bits(frame->bounds[1][2]), bits(frame->localOrigin[0]),
			bits(frame->localOrigin[1]), bits(frame->localOrigin[2]), bits(frame->radius), frame->name, data);
	}
	lod = (mdrLOD_t *)((byte *)mdr + mdr->ofsLODs);
	for (i = 0; i < mdr->numLODs; i++) {
		surface = (mdrSurface_t *)((byte *)lod + lod->ofsSurfaces);
		for (j = 0; j < lod->numSurfaces; j++) {
			data = 2166136261u;
			vertex = (mdrVertex_t *)((byte *)surface + surface->ofsVerts);
			for (k = 0; k < surface->numVerts; k++) {
				data = fnv_u32(data, bits(vertex->normal[0]));
				data = fnv_u32(data, bits(vertex->normal[1]));
				data = fnv_u32(data, bits(vertex->normal[2]));
				data = fnv_u32(data, bits(vertex->texCoords[0]));
				data = fnv_u32(data, bits(vertex->texCoords[1]));
				data = fnv_u32(data, (unsigned)vertex->numWeights);
				for (w = 0; w < vertex->numWeights; w++) {
					data = fnv_u32(data, (unsigned)vertex->weights[w].boneIndex);
					data = fnv_u32(data, bits(vertex->weights[w].boneWeight));
					data = fnv_u32(data, bits(vertex->weights[w].offset[0]));
					data = fnv_u32(data, bits(vertex->weights[w].offset[1]));
					data = fnv_u32(data, bits(vertex->weights[w].offset[2]));
				}
				vertex = (mdrVertex_t *)&vertex->weights[vertex->numWeights];
			}
			tris = 2166136261u;
			triangle = (int *)((byte *)surface + surface->ofsTriangles);
			for (k = 0; k < surface->numTriangles * 3; k++) tris = fnv_u32(tris, (unsigned)triangle[k]);
			printf("surface %d %d name=%s shader=%s verts %d triangles %d data %08x %08x\n", i, j, surface->name,
				surface->shader, surface->numVerts, surface->numTriangles, data, tris);
			surface = (mdrSurface_t *)((byte *)surface + surface->ofsEnd);
		}
		lod = (mdrLOD_t *)((byte *)lod + lod->ofsEnd);
	}
	tag = (mdrTag_t *)((byte *)mdr + mdr->ofsTags);
	for (i = 0; i < mdr->numTags; i++, tag++) printf("tagdef %d bone %d name=%s\n", i, tag->boneIndex, tag->name);
	R_ModelBounds(1, mins, maxs);
	printf("bounds %08x %08x %08x %08x %08x %08x\n", bits(mins[0]), bits(mins[1]), bits(mins[2]), bits(maxs[0]),
		bits(maxs[1]), bits(maxs[2]));
}

static mdrSurface_t *surface_of(mdrHeader_t *mdr, int lodNumber, int surfaceNumber) {
	mdrLOD_t *lod = (mdrLOD_t *)((byte *)mdr + mdr->ofsLODs);
	mdrSurface_t *surface;
	int i;
	for (i = 0; i < lodNumber; i++) lod = (mdrLOD_t *)((byte *)lod + lod->ofsEnd);
	surface = (mdrSurface_t *)((byte *)lod + lod->ofsSurfaces);
	for (i = 0; i < surfaceNumber; i++) surface = (mdrSurface_t *)((byte *)surface + surface->ofsEnd);
	return surface;
}

static void skin(const char *name, int lodNumber, int surfaceNumber, int frame, int oldFrame, unsigned backLerp,
	int base) {
	static trRefEntity_t entity;
	mdrHeader_t *mdr = g_loaded[find(name) - g_samples];
	unsigned xyz = 2166136261u, normal = 2166136261u, st = 2166136261u, indexes = 2166136261u;
	int i, k;
	memset(&entity, 0, sizeof(entity));
	entity.e.frame = frame;
	entity.e.oldframe = oldFrame;
	entity.e.backlerp = frombits(backLerp);
	backEnd.currentEntity = &entity;
	memset(&tess, 0, sizeof(tess));
	tess.numVertexes = base;
	tess.numIndexes = base;
	RB_MDRSurfaceAnim(surface_of(mdr, lodNumber, surfaceNumber));
	for (i = base; i < tess.numVertexes; i++) {
		for (k = 0; k < 3; k++) {
			xyz = fnv_u32(xyz, bits(tess.xyz[i][k]));
			normal = fnv_u32(normal, bits(tess.normal[i][k]));
		}
		for (k = 0; k < 2; k++) st = fnv_u32(st, bits(tess.texCoords[i][0][k]));
	}
	for (i = base; i < tess.numIndexes; i++) indexes = fnv_u32(indexes, (unsigned)tess.indexes[i]);
	printf("skin %s %d %d %d %d %08x %d -> %d %d %08x %08x %08x %08x %08x\n", name, lodNumber, surfaceNumber, frame,
		oldFrame, backLerp, base, tess.numVertexes, tess.numIndexes, bits(tess.xyz[base][0]), xyz, normal, st, indexes);
}

static void lerp_tag(const char *name, int start, int end, unsigned fraction, const char *tagName) {
	orientation_t tag;
	int result, i;
	g_model.type = MOD_MDR;
	g_model.modelData = g_loaded[find(name) - g_samples];
	g_model.md3[0] = NULL;
	result = R_LerpTag(&tag, 1, start, end, frombits(fraction), tagName);
	printf("tag %s %d %d %08x %s -> %d %08x %08x %08x", name, start, end, fraction, tagName, result, bits(tag.origin[0]),
		bits(tag.origin[1]), bits(tag.origin[2]));
	for (i = 0; i < 3; i++) printf(" %08x %08x %08x", bits(tag.axis[i][0]), bits(tag.axis[i][1]), bits(tag.axis[i][2]));
	printf("\n");
}

static void uncompress(const char *hex) {
	unsigned char comp[24];
	float mat[3][4];
	unsigned byte;
	int i, j;
	for (i = 0; i < 24; i++) {
		sscanf(hex + i * 2, "%2x", &byte);
		comp[i] = (unsigned char)byte;
	}
	MC_UnCompress(mat, comp);
	printf("uncompress %s ->", hex);
	for (i = 0; i < 3; i++)
		for (j = 0; j < 4; j++) printf(" %08x", bits(mat[i][j]));
	printf("\n");
}

int main(int argc, char **argv) {
	char line[512], name[64], base[64], field[64], tagName[64], hex[64];
	int seed, frames, bones, compressed, lods, tags, longNames, number, lodNumber, surfaceNumber, frame, oldFrame, start,
		end, baseVertex;
	unsigned lerp;
	FILE *cases = fopen(argv[1], "r");
	ri.Hunk_Alloc = ri_hunk;
	ri.Printf = ri_printf;
	printf("sizes header %d surface %d frame %d compframe %d vertex %d weight %d tag %d lod %d scale %08x\n",
		(int)sizeof(mdrHeader_t), (int)sizeof(mdrSurface_t), (int)sizeof(mdrFrame_t), (int)sizeof(mdrCompFrame_t),
		(int)sizeof(mdrVertex_t), (int)sizeof(mdrWeight_t), (int)sizeof(mdrTag_t), (int)sizeof(mdrLOD_t),
		bits(MC_SCALE_VECT));
	while (fgets(line, sizeof(line), cases)) {
		if (sscanf(line, "model %63s seed %d frames %d bones %d compressed %d lods %d tags %d longnames %d", name, &seed,
			&frames, &bones, &compressed, &lods, &tags, &longNames) == 8) {
			build(name, seed, frames, bones, compressed, lods, tags, longNames);
			printf("model %s size %d fnv %08x\n", name, g_samples[g_numSamples - 1].size,
				fnv_bytes(g_samples[g_numSamples - 1].data, g_samples[g_numSamples - 1].size));
		} else if (sscanf(line, "variant %63s %63s %63s %d", name, base, field, &number) == 4) {
			variant(name, base, field, number);
			printf("model %s size %d fnv %08x\n", name, g_samples[g_numSamples - 1].size,
				fnv_bytes(g_samples[g_numSamples - 1].data, g_samples[g_numSamples - 1].size));
		} else if (sscanf(line, "load %63s", name) == 1) {
			load(name);
		} else if (sscanf(line, "skin %63s %d %d %d %d %x %d", name, &lodNumber, &surfaceNumber, &frame, &oldFrame, &lerp,
			&baseVertex) == 7) {
			skin(name, lodNumber, surfaceNumber, frame, oldFrame, lerp, baseVertex);
		} else if (sscanf(line, "tag %63s %d %d %x %63s", name, &start, &end, &lerp, tagName) == 5) {
			lerp_tag(name, start, end, lerp, tagName);
		} else if (sscanf(line, "uncompress %48s", hex) == 1) {
			uncompress(hex);
		}
	}
	return 0;
}
