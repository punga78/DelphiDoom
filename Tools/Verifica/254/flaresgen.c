/*
 * flaresgen.c - the REAL light flares of the renderer of Quake III (issue #254, r_flares).
 *
 * build-flares.sh compiles renderer/tr_flares.c as it is (R_ClearFlares, RB_AddFlare, RB_AddDlightFlares,
 * RB_TestFlare, RB_RenderFlare, RB_RenderFlares: it is included here, to read the chain of the flares) with
 * game/q_math.c, game/q_shared.c and R_TransformModelToClip and R_TransformClipToWindow cut out of
 * renderer/tr_main.c. The qgl* pointers print every call in the format of TQ3GlRecordingSink; qglReadPixels is
 * simulated: it gives the depths of the case, in order (1 when they are over). RB_BeginSurface and RB_EndSurface
 * only keep and print what RB_RenderFlare put in tess. bcc32c (clang, 32 bit), x87 with the precision control at 24
 * bits as marksgen.c: every operation is rounded to a float, as SSE and the Delphi port do.
 *
 * Cases, one per line (floats as the 8 hex digits of their bits), run in order in one process:
 *     clear
 *     cvars <r_flares> <r_flareSize> <r_flareFade>
 *     view <frameCount> <sceneNum> <isPortal> <x> <y> <width> <height> <time> <identityLight> <origin 3>
 *          <modelMatrix 16> <projectionMatrix 16>
 *     add <surface> <fogNum> <point 3> <color 3> <hasNormal> <normal 3>
 *     dlights <numFogs> <(mins 3, maxs 3) of the fogs 1..numFogs-1> <count> <(origin 3, color 3) of each>
 *     render <count> <depth of each>
 * Output: what each case printed, and after a render the chain of the flares and the counters.
 *
 *     flaresgen gen > cases
 *     flaresgen run <cases>
 *
 * Licensed under the GNU General Public License, version 2 or later (it links code of the Quake III Arena GPL Source
 * Code, id Software).
 */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <stdarg.h>
#include <float.h>
#include <math.h>

#include "tr_local.h"

#define MAX_DEPTHS 256
#define MAX_TEST_DLIGHTS 32
#define MAX_TEST_FOGS 8

glstate_t glState;
trGlobals_t tr;
shaderCommands_t tess;
backEndState_t backEnd;
refimport_t ri;

static cvar_t cv_flares, cv_size, cv_fade;
cvar_t *r_flares = &cv_flares;
cvar_t *r_flareSize = &cv_size;
cvar_t *r_flareFade = &cv_fade;

void Com_Error(int level, const char *fmt, ...) { va_list a; va_start(a, fmt); vfprintf(stderr, fmt, a); va_end(a); exit(2); }
void Com_Printf(const char *fmt, ...) {}
void Com_Memset(void *dest, const int val, const size_t count) { memset(dest, val, count); }
void Com_Memcpy(void *dest, const void *src, const size_t count) { memcpy(dest, src, count); }

static unsigned bits(float f) { unsigned u; memcpy(&u, &f, 4); return u; }

static void dbits(double d) {
	unsigned long long u;
	memcpy(&u, &d, 8);
	printf("#%016llX", u);
}

static float g_depths[MAX_DEPTHS];
static int g_numDepths, g_nextDepth;

static void APIENTRY p_ReadPixels(GLint x, GLint y, GLsizei width, GLsizei height, GLenum format, GLenum type,
	GLvoid *pixels) {
	float depth = 1.0f;
	printf("glReadPixels(%d,%d,%d,%d,$%04X,$%04X)\n", x, y, width, height, format, type);
	if (g_nextDepth < g_numDepths) {
		depth = g_depths[g_nextDepth++];
	}
	*(float *)pixels = depth;
}
static void APIENTRY p_Disable(GLenum cap) { printf("glDisable($%04X)\n", cap); }
static void APIENTRY p_PushMatrix(void) { printf("glPushMatrix()\n"); }
static void APIENTRY p_PopMatrix(void) { printf("glPopMatrix()\n"); }
static void APIENTRY p_LoadIdentity(void) { printf("glLoadIdentity()\n"); }
static void APIENTRY p_MatrixMode(GLenum mode) { printf("glMatrixMode($%04X)\n", mode); }
static void APIENTRY p_Ortho(GLdouble l, GLdouble r, GLdouble b, GLdouble t, GLdouble n, GLdouble f) {
	printf("glOrtho(");
	dbits(l); printf(",");
	dbits(r); printf(",");
	dbits(b); printf(",");
	dbits(t); printf(",");
	dbits(n); printf(",");
	dbits(f); printf(")\n");
}

void (APIENTRY *qglReadPixels)(GLint x, GLint y, GLsizei width, GLsizei height, GLenum format, GLenum type,
	GLvoid *pixels) = p_ReadPixels;
void (APIENTRY *qglDisable)(GLenum cap) = p_Disable;
void (APIENTRY *qglPushMatrix)(void) = p_PushMatrix;
void (APIENTRY *qglPopMatrix)(void) = p_PopMatrix;
void (APIENTRY *qglLoadIdentity)(void) = p_LoadIdentity;
void (APIENTRY *qglMatrixMode)(GLenum mode) = p_MatrixMode;
void (APIENTRY *qglOrtho)(GLdouble left, GLdouble right, GLdouble bottom, GLdouble top, GLdouble zNear,
	GLdouble zFar) = p_Ortho;

static int g_fog;

void RB_BeginSurface(shader_t *shader, int fogNum) {
	g_fog = fogNum;
	tess.numVertexes = 0;
	tess.numIndexes = 0;
}

void RB_EndSurface(void) {
	int i;
	printf("quad fog=%d vertexes=%d", g_fog, tess.numVertexes);
	for (i = 0; i < tess.numVertexes; i++) {
		printf(" #%08X #%08X #%08X #%08X %d %d %d %d", bits(tess.xyz[i][0]), bits(tess.xyz[i][1]),
			bits(tess.texCoords[i][0][0]), bits(tess.texCoords[i][0][1]), tess.vertexColors[i][0],
			tess.vertexColors[i][1], tess.vertexColors[i][2], tess.vertexColors[i][3]);
	}
	printf(" indexes");
	for (i = 0; i < tess.numIndexes; i++) {
		printf(" %d", tess.indexes[i]);
	}
	printf("\n");
}

#include "q3_transform.inc"
#include "tr_flares.c"

static dlight_t g_dlights[MAX_TEST_DLIGHTS];
static fog_t g_fogs[MAX_TEST_FOGS];
static world_t g_world;

static void dump(void) {
	flare_t *f;
	for (f = r_activeFlares; f; f = f->next) {
		int surface;
		if ((char *)f->surface >= (char *)g_dlights && (char *)f->surface < (char *)(g_dlights + MAX_TEST_DLIGHTS)) {
			surface = (int)((dlight_t *)f->surface - g_dlights);
		} else {
			surface = (int)(size_t)f->surface;
		}
		printf("flare %d %d %d %d %d %d #%08X %d %d #%08X #%08X #%08X #%08X %d\n", surface, f->addedFrame,
			f->frameSceneNum, f->inPortal, f->fogNum, f->visible, bits(f->drawIntensity), f->windowX, f->windowY,
			bits(f->eyeZ), bits(f->color[0]), bits(f->color[1]), bits(f->color[2]), f->fadeTime);
	}
	printf("stats %d %d %d finish=%d\n", backEnd.pc.c_flareAdds, backEnd.pc.c_flareTests, backEnd.pc.c_flareRenders,
		glState.finishCalled);
}

static float hexf(const char *token) {
	unsigned u = (unsigned)strtoul(token, NULL, 16);
	float f;
	memcpy(&f, &u, 4);
	return f;
}

static char *next(void) {
	char *token = strtok(NULL, " \t\r\n");
	if (!token) {
		fprintf(stderr, "short case\n");
		exit(2);
	}
	return token;
}

static int nexti(void) { return atoi(next()); }
static float nextf(void) { return hexf(next()); }

static void run(FILE *file) {
	static char text[1 << 16];
	char *kind;
	int i, j, count;

	while (fgets(text, sizeof(text), file)) {
		kind = strtok(text, " \t\r\n");
		if (!kind) {
			continue;
		}
		printf("case %s\n", kind);
		if (!strcmp(kind, "clear")) {
			R_ClearFlares();
		} else if (!strcmp(kind, "cvars")) {
			cv_flares.integer = nexti();
			cv_size.value = nextf();
			cv_fade.value = nextf();
		} else if (!strcmp(kind, "view")) {
			backEnd.viewParms.frameCount = nexti();
			backEnd.viewParms.frameSceneNum = nexti();
			backEnd.viewParms.isPortal = nexti();
			backEnd.viewParms.viewportX = nexti();
			backEnd.viewParms.viewportY = nexti();
			backEnd.viewParms.viewportWidth = nexti();
			backEnd.viewParms.viewportHeight = nexti();
			backEnd.refdef.time = nexti();
			tr.identityLight = nextf();
			for (i = 0; i < 3; i++) backEnd.viewParms.or.origin[i] = nextf();
			for (i = 0; i < 16; i++) backEnd.or.modelMatrix[i] = nextf();
			for (i = 0; i < 16; i++) backEnd.viewParms.projectionMatrix[i] = nextf();
		} else if (!strcmp(kind, "add")) {
			vec3_t point, color, normal;
			int surface = nexti();
			int fog = nexti();
			int hasNormal;
			for (i = 0; i < 3; i++) point[i] = nextf();
			for (i = 0; i < 3; i++) color[i] = nextf();
			hasNormal = nexti();
			for (i = 0; i < 3; i++) normal[i] = nextf();
			RB_AddFlare((void *)(size_t)surface, fog, point, color, hasNormal ? normal : NULL);
		} else if (!strcmp(kind, "dlights")) {
			g_world.numfogs = nexti();
			g_world.fogs = g_fogs;
			tr.world = &g_world;
			for (i = 1; i < g_world.numfogs; i++) {
				for (j = 0; j < 3; j++) g_fogs[i].bounds[0][j] = nextf();
				for (j = 0; j < 3; j++) g_fogs[i].bounds[1][j] = nextf();
			}
			count = nexti();
			for (i = 0; i < count; i++) {
				for (j = 0; j < 3; j++) g_dlights[i].origin[j] = nextf();
				for (j = 0; j < 3; j++) g_dlights[i].color[j] = nextf();
			}
			backEnd.refdef.dlights = g_dlights;
			backEnd.refdef.num_dlights = count;
			RB_AddDlightFlares();
		} else if (!strcmp(kind, "render")) {
			g_numDepths = nexti();
			g_nextDepth = 0;
			for (i = 0; i < g_numDepths; i++) g_depths[i] = nextf();
			glState.finishCalled = qtrue;
			RB_RenderFlares();
			dump();
		} else {
			fprintf(stderr, "unknown case %s\n", kind);
			exit(2);
		}
	}
}

/* ---- the cases ---- */

static unsigned g_seed = 254;

static int randi(int low, int high) {
	g_seed = g_seed * 1103515245u + 12345u;
	return low + (int)((g_seed >> 8) % (unsigned)(high - low + 1));
}

/* multiples of 1/64: the same in every precision */
static float randf(int low, int high) { return randi(low * 64, high * 64) / 64.0f; }

static void put(float f) { printf(" %08X", bits(f)); }

static float g_p10, g_p11, g_p14;

static void putView(int frame, int scene, int portal, int time, float identity, float yawX, float yawY) {
	float model[16] = { 0 };
	float projection[16] = { 0 };
	float origin[3];
	float zNear = 4, zFar = 2048;
	int width = randi(0, 3) == 0 ? 320 : 640;
	int height = width == 320 ? 240 : 480;
	int i;

	for (i = 0; i < 3; i++) origin[i] = randf(-8, 8);
	/* eye = R * (p - origin): the eye looks along the direction (yawX, yawY, 0) */
	model[0] = yawY; model[4] = -yawX; model[8] = 0;
	model[1] = 0; model[5] = 0; model[9] = 1;
	model[2] = -yawX; model[6] = -yawY; model[10] = 0;
	for (i = 0; i < 3; i++) {
		model[12 + i] = -(origin[0] * model[i] + origin[1] * model[i + 4] + origin[2] * model[i + 8]);
	}
	model[15] = 1;
	projection[0] = 1.25f;
	projection[5] = 1.75f;
	projection[10] = -(zFar + zNear) / (zFar - zNear);
	projection[11] = -1;
	projection[14] = -2 * zFar * zNear / (zFar - zNear);
	g_p10 = projection[10];
	g_p11 = projection[11];
	g_p14 = projection[14];
	printf("view %d %d %d %d %d %d %d %d", frame, scene, portal, randi(0, 2) * 16, randi(0, 2) * 8, width, height, time);
	put(identity);
	for (i = 0; i < 3; i++) put(origin[i]);
	for (i = 0; i < 16; i++) put(model[i]);
	for (i = 0; i < 16; i++) put(projection[i]);
	printf("\n");
}

/* the depth of the window of a surface at that distance from the eye */
static float depthAt(float distance) {
	float screenZ = -distance;
	return ((g_p14 / screenZ + g_p10) / g_p11 + 1) / 2;
}

static void putRender(float yawX, float yawY) {
	int count = randi(0, 12), i;
	printf("render %d", count);
	for (i = 0; i < count; i++) {
		int kind = randi(0, 9);
		float depth;
		if (kind == 0) depth = 0;
		else if (kind == 1) depth = 1;
		else if (kind < 6) depth = 1.0f - randf(0, 1) / 4096.0f;
		else depth = depthAt(randf(8, 600));
		put(depth);
	}
	printf("\n");
}

static void generate(void) {
	static const float fades[] = { 7.0f, 7.0f, 7.0f, 1.0f, 0.5f, 0.0f };
	static const float sizes[] = { 40.0f, 40.0f, 40.0f, 8.0f, 640.0f };
	static const float identities[] = { 0.5f, 1.0f, 0.25f };
	int scenario, frame, i, k;

	for (scenario = 0; scenario < 36; scenario++) {
		int time = randi(0, 100000);
		int frameCount = randi(1, 50);
		float identity = identities[randi(0, 2)];
		float yawX = 1, yawY = 0;
		int frames = randi(3, 9);
		if (randi(0, 3) == 0) { yawX = 0.6f; yawY = 0.8f; }

		printf("clear\n");
		printf("cvars %d", randi(0, 9) == 0 ? 0 : 1);
		put(sizes[randi(0, 4)]);
		put(fades[randi(0, 5)]);
		printf("\n");
		for (frame = 0; frame < frames; frame++) {
			int scenes = randi(1, 3) == 3 ? 2 : 1;
			int scene;
			frameCount += randi(0, 9) == 0 ? 3 : 1;
			time += randi(0, 9) == 0 ? randi(0, 3000) : randi(0, 80);
			for (scene = 1; scene <= scenes; scene++) {
				int portal = randi(0, 4) == 0;
				int adds = randi(0, 6);
				if (scenario == 7 && frame == 1) adds = 140;
				putView(frameCount, scene, portal, time, identity, yawX, yawY);
				for (i = 0; i < adds; i++) {
					float distance = randf(1, 500);
					float side = randf(-1, 1) * distance;
					float up = randf(-1, 1) * distance * 0.75f;
					float point[3], color[3], normal[3];
					int surface = adds > 100 ? 1000 + i : 1000 + randi(0, 7);
					point[0] = yawX * distance + yawY * side;
					point[1] = yawY * distance - yawX * side;
					point[2] = up;
					for (k = 0; k < 3; k++) color[k] = randi(0, 5) == 0 ? randf(-2, 3) : randf(0, 1);
					for (k = 0; k < 3; k++) normal[k] = randf(-1, 1);
					printf("add %d %d", surface, randi(0, 2));
					for (k = 0; k < 3; k++) put(point[k]);
					for (k = 0; k < 3; k++) put(color[k]);
					printf(" %d", randi(0, 1));
					for (k = 0; k < 3; k++) put(normal[k]);
					printf("\n");
				}
				if (randi(0, 2) == 0) {
					int fogs = randi(1, 3);
					int lights = randi(0, 4);
					printf("dlights %d", fogs);
					for (i = 1; i < fogs; i++) {
						for (k = 0; k < 3; k++) put(-200.0f + 100 * (i - 1));
						for (k = 0; k < 3; k++) put(200.0f * i);
					}
					printf(" %d", lights);
					for (i = 0; i < lights; i++) {
						float distance = randf(20, 400);
						put(yawX * distance);
						put(yawY * distance);
						put(randf(-10, 10));
						for (k = 0; k < 3; k++) put(randf(0, 2));
					}
					printf("\n");
				}
				putRender(yawX, yawY);
			}
		}
	}
}

int main(int argc, char **argv) {
	FILE *file;

	_control87(PC_24, MCW_PC);
	if (argc >= 2 && !strcmp(argv[1], "gen")) {
		generate();
		return 0;
	}
	if (argc < 3 || strcmp(argv[1], "run")) {
		fprintf(stderr, "flaresgen gen | run <cases>\n");
		return 1;
	}
	file = fopen(argv[2], "r");
	if (!file) {
		fprintf(stderr, "no file %s\n", argv[2]);
		return 1;
	}
	R_ClearFlares();
	run(file);
	fclose(file);
	return 0;
}
