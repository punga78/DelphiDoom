/*
 * shadowgen.c - the REAL stencil shadows of the renderer of Quake III (issue #254, cg_shadows 2).
 *
 * build-shadow.sh compiles renderer/tr_shadows.c as it is (R_AddEdgeDef, R_RenderShadowEdges, RB_ShadowTessEnd,
 * RB_ShadowFinish) with game/q_math.c and game/q_shared.c. The qgl* pointers print every call as a line in the format
 * of TQ3GlRecordingSink (IdTech4\Q3Render\DelphiDoom.Q3Render.Backend.Gl.pas): the name and the arguments, integers
 * in decimal, enums as $XXXX, floats as # and their 32 bits; GL_Bind and GL_State print GL_Bind(white) and
 * GL_State(<bits in decimal>) (the caches of the backend are not part of tr_shadows.c: the Delphi test gives the same
 * two lines from the two procedures of TQ3StencilShadows). bcc32c (clang, 32 bit), x87 with the precision control at
 * 24 bits as marksgen.c: every operation is rounded to a float, as SSE and the Delphi port do.
 *
 * The cases (written by the Delphi test, DELPHIDOOM_Q3RENDER_SHADOW_OUT, from md3 models, the faces of the maps and
 * the batches of a game; floats as the 8 hex digits of their bits), one per line, run in this order in one process
 * (the tables of tr_shadows.c are statics and keep what a case left beyond the vertexes of the next):
 *     tess <label> <stencilBits> <isMirror> <numVertexes> <numIndexes> <lightDir 3> <xyz 3 * numVertexes>
 *          <indexes numIndexes, decimal>
 *     finish <label> <r_shadows> <stencilBits>
 * Output: "case <label>", then the lines of the calls; every run of triangle strips (glBegin($0005) ... glEnd()) is
 * folded into "strips <count> h:<FNV-1a 64 of the lines of the run, each with a \n>". SHADOWGEN_FULL=1 prints the
 * strips line by line (to find a difference).
 *
 *     shadowgen run <cases>
 *
 * Licensed under the GNU General Public License, version 2 or later (it links code of the Quake III Arena GPL Source
 * Code, id Software).
 */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <stdarg.h>
#include <float.h>

#include "tr_local.h"

/* the rest of the renderer */
glconfig_t glConfig;
trGlobals_t tr;
shaderCommands_t tess;
backEndState_t backEnd;
refimport_t ri;
static cvar_t cv_r_shadows;
cvar_t *r_shadows = &cv_r_shadows;

void Com_Error(int level, const char *fmt, ...) { va_list a; va_start(a, fmt); vfprintf(stderr, fmt, a); va_end(a); exit(2); }
void Com_Printf(const char *fmt, ...) {}
void Com_Memset(void *dest, const int val, const size_t count) { memset(dest, val, count); }
void Com_Memcpy(void *dest, const void *src, const size_t count) { memcpy(dest, src, count); }

/* the lines of one case: folded when they are written */
#define MAX_LINES 400000
static char *g_lines[MAX_LINES];
static int g_numLines;
static int g_full;

static void line(const char *fmt, ...) {
	char buffer[256];
	va_list a;
	va_start(a, fmt);
	vsnprintf(buffer, sizeof(buffer), fmt, a);
	va_end(a);
	if (g_numLines == MAX_LINES) {
		fprintf(stderr, "too many lines\n");
		exit(2);
	}
	g_lines[g_numLines++] = strdup(buffer);
}

static unsigned long long fnv(unsigned long long hash, const char *text) {
	while (*text) {
		hash ^= (unsigned char)*text++;
		hash *= 0x100000001b3ULL;
	}
	return hash;
}

static void flush(void) {
	int i = 0, count;
	unsigned long long hash;
	while (i < g_numLines) {
		if (!g_full && !strcmp(g_lines[i], "glBegin($0005)")) {
			count = 0;
			hash = 0xcbf29ce484222325ULL;
			while (i < g_numLines && !strcmp(g_lines[i], "glBegin($0005)")) {
				/* one strip: glBegin, four vertexes, glEnd */
				do {
					hash = fnv(hash, g_lines[i]);
					hash = fnv(hash, "\n");
					i++;
				} while (strcmp(g_lines[i - 1], "glEnd()"));
				count++;
			}
			printf("strips %d h:%016llx\n", count, hash);
		} else {
			printf("%s\n", g_lines[i]);
			i++;
		}
	}
	for (i = 0; i < g_numLines; i++) {
		free(g_lines[i]);
	}
	g_numLines = 0;
}

static unsigned bits(float f) { unsigned u; memcpy(&u, &f, 4); return u; }

static void APIENTRY p_Begin(GLenum mode) { line("glBegin($%04X)", mode); }
static void APIENTRY p_End(void) { line("glEnd()"); }
static void APIENTRY p_Vertex3fv(const GLfloat *v) { line("glVertex3fv(#%08X,#%08X,#%08X)", bits(v[0]), bits(v[1]), bits(v[2])); }
static void APIENTRY p_Vertex3f(GLfloat x, GLfloat y, GLfloat z) { line("glVertex3f(#%08X,#%08X,#%08X)", bits(x), bits(y), bits(z)); }
static void APIENTRY p_Enable(GLenum cap) { line("glEnable($%04X)", cap); }
static void APIENTRY p_Disable(GLenum cap) { line("glDisable($%04X)", cap); }
static void APIENTRY p_Color3f(GLfloat r, GLfloat g, GLfloat b) { line("glColor3f(#%08X,#%08X,#%08X)", bits(r), bits(g), bits(b)); }
static void APIENTRY p_Color4f(GLfloat r, GLfloat g, GLfloat b, GLfloat a) { line("glColor4f(#%08X,#%08X,#%08X,#%08X)", bits(r), bits(g), bits(b), bits(a)); }
static void APIENTRY p_ColorMask(GLboolean r, GLboolean g, GLboolean b, GLboolean a) { line("glColorMask(%d,%d,%d,%d)", r, g, b, a); }
static void APIENTRY p_StencilFunc(GLenum func, GLint ref, GLuint mask) { line("glStencilFunc($%04X,%d,%u)", func, ref, mask); }
static void APIENTRY p_StencilOp(GLenum fail, GLenum zfail, GLenum zpass) { line("glStencilOp($%04X,$%04X,$%04X)", fail, zfail, zpass); }
static void APIENTRY p_CullFace(GLenum mode) { line("glCullFace($%04X)", mode); }
static void APIENTRY p_LoadIdentity(void) { line("glLoadIdentity()"); }

void (APIENTRY *qglBegin)(GLenum mode) = p_Begin;
void (APIENTRY *qglEnd)(void) = p_End;
void (APIENTRY *qglVertex3fv)(const GLfloat *v) = p_Vertex3fv;
void (APIENTRY *qglVertex3f)(GLfloat x, GLfloat y, GLfloat z) = p_Vertex3f;
void (APIENTRY *qglEnable)(GLenum cap) = p_Enable;
void (APIENTRY *qglDisable)(GLenum cap) = p_Disable;
void (APIENTRY *qglColor3f)(GLfloat red, GLfloat green, GLfloat blue) = p_Color3f;
void (APIENTRY *qglColor4f)(GLfloat red, GLfloat green, GLfloat blue, GLfloat alpha) = p_Color4f;
void (APIENTRY *qglColorMask)(GLboolean red, GLboolean green, GLboolean blue, GLboolean alpha) = p_ColorMask;
void (APIENTRY *qglStencilFunc)(GLenum func, GLint ref, GLuint mask) = p_StencilFunc;
void (APIENTRY *qglStencilOp)(GLenum fail, GLenum zfail, GLenum zpass) = p_StencilOp;
void (APIENTRY *qglCullFace)(GLenum mode) = p_CullFace;
void (APIENTRY *qglLoadIdentity)(void) = p_LoadIdentity;

void GL_Bind(image_t *image) { line("GL_Bind(white)"); }
void GL_State(unsigned long stateVector) { line("GL_State(%lu)", stateVector); }

static trRefEntity_t g_entity;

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

/* the lines of the cases can be long: a model of 499 vertexes is some 20 kB */
#define MAX_CASE_LINE (1 << 20)
static char g_case[MAX_CASE_LINE];

int main(int argc, char **argv) {
	FILE *f;
	char *kind, *label;
	int i, j, numVertexes, numIndexes;

	_control87(PC_24, MCW_PC);
	g_full = getenv("SHADOWGEN_FULL") != NULL;
	if (argc < 3 || strcmp(argv[1], "run")) {
		fprintf(stderr, "shadowgen run <cases>\n");
		return 1;
	}
	f = fopen(argv[2], "r");
	if (!f) {
		fprintf(stderr, "no file %s\n", argv[2]);
		return 1;
	}
	backEnd.currentEntity = &g_entity;
	while (fgets(g_case, sizeof(g_case), f)) {
		kind = strtok(g_case, " \t\r\n");
		if (!kind) {
			continue;
		}
		label = next();
		printf("case %s\n", label);
		if (!strcmp(kind, "tess")) {
			glConfig.stencilBits = atoi(next());
			backEnd.viewParms.isMirror = atoi(next());
			numVertexes = atoi(next());
			numIndexes = atoi(next());
			if (numVertexes > SHADER_MAX_VERTEXES || numIndexes > SHADER_MAX_INDEXES) {
				fprintf(stderr, "case too big\n");
				return 2;
			}
			for (j = 0; j < 3; j++) {
				g_entity.lightDir[j] = hexf(next());
			}
			for (i = 0; i < numVertexes; i++) {
				for (j = 0; j < 3; j++) {
					tess.xyz[i][j] = hexf(next());
				}
			}
			for (i = 0; i < numIndexes; i++) {
				tess.indexes[i] = (glIndex_t)atoi(next());
			}
			tess.numVertexes = numVertexes;
			tess.numIndexes = numIndexes;
			RB_ShadowTessEnd();
		} else if (!strcmp(kind, "finish")) {
			r_shadows->integer = atoi(next());
			glConfig.stencilBits = atoi(next());
			RB_ShadowFinish();
		} else {
			fprintf(stderr, "unknown case %s\n", kind);
			return 2;
		}
		flush();
	}
	fclose(f);
	return 0;
}
