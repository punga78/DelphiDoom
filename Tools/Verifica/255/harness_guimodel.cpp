// Issue #255 (Doom 3, phase 8, the guis drawn): driver of the parity harness of the gui model. Written for this repository
// (GPL v2 or later). It is linked with the REAL idlib (built as in Tools\Verifica\108) and with the REAL renderer code that
// Build-Harness-GuiModel.ps1 cuts out of Reference\doom3\neo at build time and puts where the @@...@@ markers are (nothing of
// Doom 3 is stored in the repository):
//   GuiModel.h      the class idGuiModel and guiModelSurface_t
//   GuiModel.cpp    whole but WriteToDemo, ReadFromDemo and EmitFullScreen
//   tr_main.cpp     myGlMultMatrix
//   tr_guisurf.cpp  R_SurfaceToTextureAxis, R_RenderGuiSurf
// The material, the view, the frame allocator, the vertex cache, R_AddDrawSurf and the gui are fakes with the members the real
// code uses; glConfig.isInitialized is true.
//
// Usage: harness_guimodel.exe <input> <golden.txt>
//
// INPUT (any other line is skipped, so the goldens of Tools\Verifica\111 can be given as they are):
//   ## <name>                      a new case: the model is flushed and cleared, the line is copied
//   > <anything>                   an operation of a gui scenario: the model is flushed
//   C r g b a                      SetColor (a float is its bits, %08X, when the word has exactly 8 hex digits, otherwise a
//                                  decimal number; the same for every float below)
//   Q <mat> <clip> x y z s t (x4)  DrawStretchPic of the four vertexes with the indexes 3 0 2 2 0 1 of idDeviceContext and the
//                                  rectangle 0 0 640 480 of the defaults of RenderSystem.h ('-' is no material)
//   PIC <mat> x y w h s1 t1 s2 t2  DrawStretchPic of a rectangle
//   TRI <mat> p1 p2 p3 t1 t2 t3    DrawStretchTri (six idVec2, x then y)
//   flush                          the surfaces of the model, then Clear
//   view m0 .. m15                 the model view matrix of the world space of the view
//   surface                        a new gui surface: the 'v' and 'i' lines that follow are its own
//   v x y z s t                    a vertex of the gui surface
//   i a b c                        a triangle of the gui surface
//   gui                            the draw lines up to 'endgui' are what the gui draws in Redraw (not run now)
//   render <time> <depthHack> m0 .. m15   R_SurfaceToTextureAxis of the surface (printed), then R_RenderGuiSurf with the model
//                                  matrix of the surface: R_AddDrawSurf prints what the gui model emits
//   axis                           R_SurfaceToTextureAxis of the surface (printed), from a zero origin
//   skip 0|1                       r_skipGuiShaders
//   recursion <n>                  tr.guiRecursionLevel
// GOLDEN: see Flush and R_AddDrawSurf.
#include "../idlib/precompiled.h"
#pragma hdrstop
#include "../idlib/math/Simd_Generic.h"
#include <vector>

// the collision harness of 108 has a reduced srfTriangles_t of its own: the one of this harness gets another name
#define srfTriangles_s hSrfTriangles_s
#define srfTriangles_t hSrfTriangles_t

static FILE *g_out;

typedef int glIndex_t;
struct vertCache_s { int unused; };

class HMaterial {
public:
	char name[256];
	void EnsureNotPurged( void ) {}
	const char *GetName( void ) const { return name; }
};
#define idMaterial HMaterial

typedef struct srfTriangles_s {
	int numVerts;
	idDrawVert *verts;
	int numIndexes;
	glIndex_t *indexes;
	struct vertCache_s *ambientCache;
} srfTriangles_t;

struct HRenderEntity { float shaderParms[12]; };
#define renderEntity_t HRenderEntity
struct HScreenRect { int x1, y1, x2, y2; };
#define idScreenRect HScreenRect
typedef struct viewEntity_s {
	float modelMatrix[16];
	float modelViewMatrix[16];
	bool weaponDepthHack;
} viewEntity_t;
typedef struct drawSurf_s {
	const srfTriangles_t *geo;
	const viewEntity_t *space;
} drawSurf_t;
struct HRenderView { int time; };
struct HViewDef { HRenderView renderView; viewEntity_t worldSpace; HScreenRect scissor; };
struct HPerformance { int c_guiSurfs; };
class idGuiModel;
struct HTr { HViewDef *viewDef; const idMaterial *defaultMaterial; idGuiModel *guiModel; int guiRecursionLevel; HPerformance pc; };
static HTr tr;
struct HGlConfig { bool isInitialized; };
static HGlConfig glConfig = { true };
struct HCVar { int value; int GetInteger( void ) const { return value; } };
static HCVar r_skipGuiShaders = { 0 };

void *R_FrameAlloc( int bytes ) { return calloc( bytes > 0 ? bytes : 1, 1 ); }
void *R_ClearedFrameAlloc( int bytes ) { return calloc( bytes > 0 ? bytes : 1, 1 ); }
struct HVertexCache {
	struct vertCache_s *AllocFrameTemp( void *data, int bytes ) { static vertCache_s cache; return &cache; }
};
static HVertexCache vertexCache;
void R_AddDrawSurf( const srfTriangles_t *tri, const viewEntity_t *space, const renderEntity_t *renderEntity, const idMaterial *shader,
		const HScreenRect &scissor );
class idDemoFile;

// the gui of R_RenderGuiSurf: Redraw replays the draw lines of the scenario
class idUserInterface {
public:
	std::vector<idStr> lines;
	void Redraw( int time );
};

// ------------------------------------------------------------------------------------------ the real code

@@TRMAIN@@

#define private public
@@GUIMODEL_H@@
#undef private

@@GUIMODEL_CPP@@

@@GUISURF@@

// ------------------------------------------------------------------------------------------ the driver

static unsigned int Bits( float f ) { unsigned int u; memcpy( &u, &f, 4 ); return u; }
// a float: its bits when the word is exactly 8 hex digits, otherwise a decimal number
static float Float( const char *word ) {
	bool hex = strlen( word ) == 8;
	for ( const char *p = word; hex && *p; p++ ) {
		hex = isxdigit( (unsigned char)*p ) != 0;
	}
	if ( !hex ) {
		return (float)atof( word );
	}
	unsigned int u = (unsigned int)strtoul( word, NULL, 16 );
	float f;
	memcpy( &f, &u, 4 );
	return f;
}

static std::vector<HMaterial *> g_materials;
static const idMaterial *FindMaterial( const char *name ) {
	if ( strcmp( name, "-" ) == 0 ) {
		return NULL;
	}
	for ( size_t i = 0; i < g_materials.size(); i++ ) {
		if ( strcmp( g_materials[i]->name, name ) == 0 ) {
			return g_materials[i];
		}
	}
	HMaterial *m = new HMaterial;
	strcpy( m->name, name );
	g_materials.push_back( m );
	return m;
}

static std::vector<idStr> Words( const char *line ) {
	std::vector<idStr> w;
	idStr cur;
	for ( const char *p = line; *p; p++ ) {
		if ( *p == ' ' || *p == '\t' || *p == '\r' || *p == '\n' ) {
			if ( cur.Length() > 0 ) {
				w.push_back( cur );
			}
			cur.Clear();
		} else {
			cur += *p;
		}
	}
	if ( cur.Length() > 0 ) {
		w.push_back( cur );
	}
	return w;
}

static void PrintVert( const char *tag, const idDrawVert &v ) {
	fprintf( g_out, "%s %08X %08X %08X %08X %08X\n", tag, Bits( v.xyz[0] ), Bits( v.xyz[1] ), Bits( v.xyz[2] ), Bits( v.st[0] ),
		Bits( v.st[1] ) );
}

static void PrintMatrix( const char *tag, const float m[16] ) {
	fprintf( g_out, "%s", tag );
	for ( int i = 0; i < 16; i++ ) {
		fprintf( g_out, " %08X", Bits( m[i] ) );
	}
	fprintf( g_out, "\n" );
}

// the draw calls of a line: true if the line was one
static bool RunDraw( idGuiModel &model, const std::vector<idStr> &w ) {
	if ( w.empty() ) {
		return false;
	}
	if ( w[0] == "C" && w.size() == 5 ) {
		model.SetColor( Float( w[1].c_str() ), Float( w[2].c_str() ), Float( w[3].c_str() ), Float( w[4].c_str() ) );
		return true;
	}
	if ( w[0] == "Q" && w.size() == 23 ) {
		idDrawVert verts[4];
		glIndex_t indexes[6] = { 3, 0, 2, 2, 0, 1 };
		for ( int i = 0; i < 4; i++ ) {
			verts[i].Clear();
			verts[i].xyz.Set( Float( w[3 + i * 5].c_str() ), Float( w[4 + i * 5].c_str() ), Float( w[5 + i * 5].c_str() ) );
			verts[i].st.Set( Float( w[6 + i * 5].c_str() ), Float( w[7 + i * 5].c_str() ) );
			verts[i].normal.Set( 0, 0, 1 );
			verts[i].tangents[0].Set( 1, 0, 0 );
			verts[i].tangents[1].Set( 0, 1, 0 );
		}
		model.DrawStretchPic( verts, indexes, 4, 6, FindMaterial( w[1].c_str() ), atoi( w[2].c_str() ) != 0, 0.0f, 0.0f, 640.0f, 480.0f );
		return true;
	}
	if ( w[0] == "PIC" && w.size() == 10 ) {
		model.DrawStretchPic( Float( w[2].c_str() ), Float( w[3].c_str() ), Float( w[4].c_str() ), Float( w[5].c_str() ),
			Float( w[6].c_str() ), Float( w[7].c_str() ), Float( w[8].c_str() ), Float( w[9].c_str() ), FindMaterial( w[1].c_str() ) );
		return true;
	}
	if ( w[0] == "TRI" && w.size() == 14 ) {
		idVec2 p[6];
		for ( int i = 0; i < 6; i++ ) {
			p[i].Set( Float( w[2 + i * 2].c_str() ), Float( w[3 + i * 2].c_str() ) );
		}
		model.DrawStretchTri( p[0], p[1], p[2], p[3], p[4], p[5], FindMaterial( w[1].c_str() ) );
		return true;
	}
	return false;
}

void idUserInterface::Redraw( int time ) {
	fprintf( g_out, "REDRAW %d\n", time );
	for ( size_t i = 0; i < lines.size(); i++ ) {
		RunDraw( *tr.guiModel, Words( lines[i].c_str() ) );
	}
}

// the surfaces of the model, then Clear (nothing is printed for a model without vertexes)
static void Flush( idGuiModel &model ) {
	if ( model.verts.Num() > 0 ) {
		fprintf( g_out, "MODEL %d %d %d\n", model.surfaces.Num(), model.verts.Num(), model.indexes.Num() );
		for ( int s = 0; s < model.surfaces.Num(); s++ ) {
			const guiModelSurface_t &surf = model.surfaces[s];
			fprintf( g_out, "S %d %s %08X %08X %08X %08X %d %d %d %d\n", s, surf.material ? surf.material->GetName() : "-",
				Bits( surf.color[0] ), Bits( surf.color[1] ), Bits( surf.color[2] ), Bits( surf.color[3] ), surf.firstVert, surf.numVerts,
				surf.firstIndex, surf.numIndexes );
		}
		for ( int i = 0; i < model.verts.Num(); i++ ) {
			PrintVert( "V", model.verts[i] );
		}
		fprintf( g_out, "I" );
		for ( int i = 0; i < model.indexes.Num(); i++ ) {
			fprintf( g_out, " %d", model.indexes[i] );
		}
		fprintf( g_out, "\n" );
	}
	model.Clear();
}

void R_AddDrawSurf( const srfTriangles_t *tri, const viewEntity_t *space, const renderEntity_t *renderEntity, const idMaterial *shader,
		const HScreenRect &scissor ) {
	fprintf( g_out, "E %s %08X %08X %08X %08X %d %d %d\n", shader ? shader->GetName() : "-", Bits( renderEntity->shaderParms[0] ),
		Bits( renderEntity->shaderParms[1] ), Bits( renderEntity->shaderParms[2] ), Bits( renderEntity->shaderParms[3] ), tri->numVerts,
		tri->numIndexes, (int)space->weaponDepthHack );
	PrintMatrix( "EM", space->modelMatrix );
	PrintMatrix( "EMV", space->modelViewMatrix );
	for ( int i = 0; i < tri->numVerts; i++ ) {
		PrintVert( "EV", tri->verts[i] );
	}
	fprintf( g_out, "EI" );
	for ( int i = 0; i < tri->numIndexes; i++ ) {
		fprintf( g_out, " %d", tri->indexes[i] );
	}
	fprintf( g_out, "\n" );
}

int main( int argc, char **argv ) {
	if ( argc < 3 ) {
		printf( "usage: harness_guimodel <input> <golden.txt>\n" );
		return 2;
	}
	static idSIMD_Generic generic;
	SIMDProcessor = &generic;
	idMath::Init();
	// the strings longer than the base buffer come from the block allocator of idStr
	idStr::InitMemory();

	FILE *in = fopen( argv[1], "rt" );
	if ( in == NULL ) {
		printf( "cannot open %s\n", argv[1] );
		return 2;
	}
	g_out = fopen( argv[2], "wt" );
	if ( g_out == NULL ) {
		printf( "cannot write %s\n", argv[2] );
		return 2;
	}

	static HViewDef viewDef;
	memset( &viewDef, 0, sizeof( viewDef ) );
	tr.viewDef = &viewDef;
	tr.defaultMaterial = FindMaterial( "_default" );
	static idGuiModel model;
	tr.guiModel = &model;
	model.Clear();

	std::vector<idDrawVert> verts;
	std::vector<glIndex_t> indexes;
	idUserInterface gui;
	bool inGui = false;

	static char line[65536];
	bool first = true;
	while ( fgets( line, sizeof( line ), in ) != NULL ) {
		// the goldens of 111 may start with the byte order mark of UTF-8
		if ( first && (unsigned char)line[0] == 0xEF && (unsigned char)line[1] == 0xBB && (unsigned char)line[2] == 0xBF ) {
			memmove( line, line + 3, strlen( line + 3 ) + 1 );
		}
		first = false;
		std::vector<idStr> w = Words( line );
		if ( w.empty() || w[0][0] == '#' && w[0] != "##" ) {
			continue;
		}
		if ( inGui ) {
			if ( w[0] == "endgui" ) {
				inGui = false;
			} else {
				gui.lines.push_back( line );
			}
			continue;
		}
		if ( w[0] == "##" ) {
			Flush( model );
			fprintf( g_out, "%s", line );
			if ( line[strlen( line ) - 1] != '\n' ) {
				fprintf( g_out, "\n" );
			}
		} else if ( w[0] == ">" || w[0] == "flush" ) {
			Flush( model );
		} else if ( RunDraw( model, w ) ) {
		} else if ( w[0] == "view" && w.size() == 17 ) {
			for ( int i = 0; i < 16; i++ ) {
				viewDef.worldSpace.modelViewMatrix[i] = Float( w[1 + i].c_str() );
			}
		} else if ( w[0] == "surface" ) {
			verts.clear();
			indexes.clear();
			gui.lines.clear();
		} else if ( w[0] == "v" && w.size() == 6 ) {
			idDrawVert v;
			v.Clear();
			v.xyz.Set( Float( w[1].c_str() ), Float( w[2].c_str() ), Float( w[3].c_str() ) );
			v.st.Set( Float( w[4].c_str() ), Float( w[5].c_str() ) );
			verts.push_back( v );
		} else if ( w[0] == "i" && w.size() == 4 ) {
			indexes.push_back( atoi( w[1].c_str() ) );
			indexes.push_back( atoi( w[2].c_str() ) );
			indexes.push_back( atoi( w[3].c_str() ) );
		} else if ( w[0] == "gui" ) {
			inGui = true;
		} else if ( w[0] == "skip" && w.size() == 2 ) {
			r_skipGuiShaders.value = atoi( w[1].c_str() );
		} else if ( w[0] == "recursion" && w.size() == 2 ) {
			tr.guiRecursionLevel = atoi( w[1].c_str() );
		} else if ( ( w[0] == "render" && w.size() == 19 ) || w[0] == "axis" ) {
			srfTriangles_t tri;
			memset( &tri, 0, sizeof( tri ) );
			tri.numVerts = (int)verts.size();
			tri.verts = verts.empty() ? NULL : &verts[0];
			tri.numIndexes = (int)indexes.size();
			tri.indexes = indexes.empty() ? NULL : &indexes[0];
			// the axes as R_RenderGuiSurf makes them (it starts from an origin it does not set: zero here)
			idVec3 origin( 0, 0, 0 ), axis[3];
			R_SurfaceToTextureAxis( &tri, origin, axis );
			fprintf( g_out, "AXIS %08X %08X %08X", Bits( origin[0] ), Bits( origin[1] ), Bits( origin[2] ) );
			for ( int a = 0; a < 3; a++ ) {
				fprintf( g_out, " %08X %08X %08X", Bits( axis[a][0] ), Bits( axis[a][1] ), Bits( axis[a][2] ) );
			}
			fprintf( g_out, "\n" );
			if ( w[0] == "axis" ) {
				continue;
			}
			viewEntity_t space;
			memset( &space, 0, sizeof( space ) );
			for ( int i = 0; i < 16; i++ ) {
				space.modelMatrix[i] = Float( w[3 + i].c_str() );
			}
			space.weaponDepthHack = atoi( w[2].c_str() ) != 0;
			viewDef.renderView.time = atoi( w[1].c_str() );
			drawSurf_t surf;
			surf.geo = &tri;
			surf.space = &space;
			int before = tr.pc.c_guiSurfs;
			R_RenderGuiSurf( &gui, &surf );
			fprintf( g_out, "RENDER %d %d\n", tr.pc.c_guiSurfs - before, tr.guiRecursionLevel );
		}
	}
	Flush( model );
	fclose( g_out );
	return 0;
}
