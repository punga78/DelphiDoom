// Issue #251 (.proc models): driver of the parity harness. Written for this repository. It is linked with the REAL
// idlib of Doom 3 and with the REAL bodies of idRenderWorldLocal::ParseModel and ParseShadowModel (cut out of
// renderer\RenderWorld_load.cpp by Build-Harness-ProcModel.ps1 into parse_extract.inc), against fakes of the model
// and material managers that only keep what the two functions give them.
//
// Usage: harness.exe <cases.txt> <golden.txt>
//
// CASES: one per line "name|kind|text", kind "model" or "shadow", text = what follows the keyword in the .proc
// (the two characters \n stand for a new line). Lines that are empty or start with '#' are skipped.
//
// GOLDEN: "MODEL <name> <key> | <values>"; floats are the 8 hex digits of their bits.
//   error                      the case raised a lexer error
//   head   [model name] <number of surfaces>
//   s<i>   [material] <vertices> <indexes>              (shadow: ... <no caps> <no front caps> <cap plane bits>)
//   s<i>v<j>  x y z s t nx ny nz                        (shadow: x y z w)
//   s<i>i  the indexes
//   s<i>b  the bounds of a shadow model, min then max
//   next   the token that follows what was read, or <end>
#include "../idlib/precompiled.h"
#pragma hdrstop

idSys *idLib::sys = 0;
idCommon *idLib::common = 0;
idFileSystem *idLib::fileSystem = 0;
idCVarSystem *idLib::cvarSystem = 0;
idSys *sys = 0;
idCommon *common = 0;
idFileSystem *fileSystem = 0;
void idLib::Error( const char *fmt, ... ) { throw idException( fmt ); }
void idLib::Warning( const char *, ... ) {}
bool Swap_IsBigEndian( void ) { return false; }

typedef int glIndex_t;
struct shadowCache_t { idVec4 xyz; };
struct srfTriangles_t {
	idBounds bounds;
	int numVerts; idDrawVert *verts;
	int numIndexes; glIndex_t *indexes;
	shadowCache_t *shadowVertexes;
	int numShadowIndexesNoCaps, numShadowIndexesNoFrontCaps, shadowCapPlaneBits;
};
class idMaterial { public: idStr name; void AddReference() {} };
struct modelSurface_t { int id; const idMaterial *shader; srfTriangles_t *geometry; };
class idRenderModel {
public:
	idStr name; idList<modelSurface_t> surfaces;
	void InitEmpty( const char *n ) { name = n; }
	void AddSurface( modelSurface_t s ) { surfaces.Append( s ); }
	void FinishSurfaces() {}
};
class idRenderModelManagerFake { public: idRenderModel *AllocModel() { return new idRenderModel; } };
class idDeclManagerFake { public: const idMaterial *FindMaterial( const char *n ) { idMaterial *m = new idMaterial; m->name = n; return m; } };
static idRenderModelManagerFake modelManager; idRenderModelManagerFake *renderModelManager = &modelManager;
static idDeclManagerFake declManagerFake; idDeclManagerFake *declManager = &declManagerFake;
static idMaterial defaultMaterial;
struct { idMaterial *defaultMaterial; } tr = { &defaultMaterial };
static srfTriangles_t *R_AllocStaticTriSurf() { return new srfTriangles_t(); }
static void R_AllocStaticTriSurfVerts( srfTriangles_t *t, int n ) { t->verts = (idDrawVert *)calloc( n + 1, sizeof( idDrawVert ) ); }
static void R_AllocStaticTriSurfShadowVerts( srfTriangles_t *t, int n ) { t->shadowVertexes = (shadowCache_t *)calloc( n + 1, sizeof( shadowCache_t ) ); }
static void R_AllocStaticTriSurfIndexes( srfTriangles_t *t, int n ) { t->indexes = (glIndex_t *)calloc( n + 1, sizeof( glIndex_t ) ); }

class idRenderWorldLocal {
public:
	idRenderModel *ParseModel( idLexer *src );
	idRenderModel *ParseShadowModel( idLexer *src );
};
#include "parse_extract.inc"

static FILE *g_golden;
static void F( float f ) { unsigned u; memcpy( &u, &f, 4 ); fprintf( g_golden, " #%08x", u ); }

static void Case( const char *name, bool shadow, const idStr &text ) {
	idLexer lex( LEXFL_NOSTRINGCONCAT | LEXFL_NODOLLARPRECOMPILE );
	lex.LoadMemory( text.c_str(), text.Length(), name );
	idRenderWorldLocal world;
	idRenderModel *model;
	try {
		model = shadow ? world.ParseShadowModel( &lex ) : world.ParseModel( &lex );
	} catch ( idException & ) {
		fprintf( g_golden, "MODEL %s error |\n", name );
		return;
	}
	fprintf( g_golden, "MODEL %s head | [%s] %d\n", name, model->name.c_str(), model->surfaces.Num() );
	for ( int i = 0; i < model->surfaces.Num(); i++ ) {
		srfTriangles_t *t = model->surfaces[i].geometry;
		fprintf( g_golden, "MODEL %s s%d | [%s] %d %d", name, i, model->surfaces[i].shader->name.c_str(), t->numVerts, t->numIndexes );
		if ( shadow ) {
			fprintf( g_golden, " %d %d %d", t->numShadowIndexesNoCaps, t->numShadowIndexesNoFrontCaps, t->shadowCapPlaneBits );
		}
		fprintf( g_golden, "\n" );
		for ( int j = 0; j < t->numVerts; j++ ) {
			fprintf( g_golden, "MODEL %s s%dv%d |", name, i, j );
			if ( shadow ) {
				for ( int k = 0; k < 4; k++ ) F( t->shadowVertexes[j].xyz[k] );
			} else {
				const idDrawVert &v = t->verts[j];
				F( v.xyz[0] ); F( v.xyz[1] ); F( v.xyz[2] ); F( v.st[0] ); F( v.st[1] );
				F( v.normal[0] ); F( v.normal[1] ); F( v.normal[2] );
			}
			fprintf( g_golden, "\n" );
		}
		fprintf( g_golden, "MODEL %s s%di |", name, i );
		for ( int j = 0; j < t->numIndexes; j++ ) fprintf( g_golden, " %d", t->indexes[j] );
		fprintf( g_golden, "\n" );
		if ( shadow ) {
			fprintf( g_golden, "MODEL %s s%db |", name, i );
			for ( int b = 0; b < 2; b++ ) for ( int k = 0; k < 3; k++ ) F( t->bounds[b][k] );
			fprintf( g_golden, "\n" );
		}
	}
	idToken token;
	fprintf( g_golden, "MODEL %s next | %s\n", name, lex.ReadToken( &token ) ? token.c_str() : "<end>" );
}

int main( int argc, char **argv ) {
	static idCommon fakeCommon;
	idLib::common = common = &fakeCommon;
	idMath::Init();
	FILE *cases = fopen( argv[1], "rb" );
	g_golden = fopen( argv[2], "wb" );
	if ( !cases || !g_golden ) return 2;
	static char line[8192];
	while ( fgets( line, sizeof( line ), cases ) ) {
		line[strcspn( line, "\r\n" )] = 0;
		if ( !line[0] || line[0] == '#' ) continue;
		char *kind = strchr( line, '|' );
		if ( !kind ) continue;
		*kind++ = 0;
		char *text = strchr( kind, '|' );
		if ( !text ) continue;
		*text++ = 0;
		idStr body = text;
		body.Replace( "\\n", "\n" );
		Case( line, strcmp( kind, "shadow" ) == 0, body );
	}
	fclose( cases );
	fclose( g_golden );
	return 0;
}
