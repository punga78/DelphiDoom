// Issue #255 (Doom 3, phase 8, ARB2 backend, slice 5): driver of the parity harness of the interactions, inside the light loop
// with its stencil shadows. Written for this repository (GPL v2 or later), on harness_stencilshadow.cpp of slice 3 (copied, not
// shared: the grammar of the scenarios has materials, images and lit surfaces). Build-Harness-Interactions.ps1 cuts the REAL code
// out of Reference\doom3\neo at build time and puts it where the @@...@@ markers are (nothing of Doom 3 is stored in the
// repository):
//   Image.h            textureType_t
//   Material.h         dynamicidImage_t, colorStage_t .. shaderStage_t, cullType_t
//   tr_local.h         class idScreenRect, tmu_t .. backEndCounters_t, the GLS_* bits, program_t, programParameter_t,
//                      drawInteraction_t
//   tr_main.cpp        idScreenRect::Equals, R_GlobalPointToLocal, R_GlobalPlaneToLocal, myGlMultMatrix
//   tr_backend.cpp     RB_SetDefaultGLState, GL_SelectTexture, GL_Cull, GL_TexEnv, GL_ClearStateDelta, GL_State
//   tr_render.cpp      RB_DrawElementsWithCounters, RB_DrawShadowElementsWithCounters, the three depth hacks,
//                      RB_RenderDrawSurfChainWithFunction, RB_GetShaderTextureMatrix, RB_DetermineLightScale,
//                      R_SetDrawInteraction, RB_SubmittInteraction, RB_CreateSingleDrawInteractions
//   tr_light.cpp       R_CreatePrivateShadowCache, R_CreateVertexProgramShadowCache
//   Simd_Generic.cpp   idSIMD_Generic::CreateVertexProgramShadowCache
//   draw_common.cpp    RB_BakeTextureMatrixIntoTexgen, RB_T_Shadow, RB_StencilShadowPass
//   draw_arb2.cpp      GL_SelectTextureNoClient, RB_ARB2_DrawInteraction, RB_ARB2_CreateDrawInteractions,
//                      RB_ARB2_DrawInteractions
//   Image_load.cpp     idImage::Bind
//   Image_init.cpp     idImageManager::BindNull
// No idlib: the types are fakes with the members the real code reads (idDrawVert has the 60 bytes of the real one). The encoder of
// the recorder and the qgl* stubs are a copy of those of harness_stencilshadow.cpp, with glColorPointer. Nothing is a stub: the
// light loop, the shadows and the interactions are all the real code.
// ONE CHANGE to the real code (declared): RB_CreateSingleDrawInteractions gets memset( &inter, 0, sizeof( inter ) ) after the
// declaration of inter, so that the members a stage has not set yet (vertexColor, the matrices of a diffuse or specular stage the
// surface does not have) are 0 as in the Delphi port instead of the garbage of the stack (undefined behaviour of the original).
// idVertexCache::Position of a NULL cache is the FatalError of the original (here common->FatalError: the command stops).
//
// Usage: harness_interactions.exe <scenario.scn> <golden.txt>
//
// SCENARIO: see Tests\Data\D3Backend\interactions\README.txt. GOLDEN: for every command that calls the backend (default, draw,
// dump) "> " and the command as written, then the GL calls it made, one per line.
#include <windows.h>
#include <gl/gl.h>
#include "glext.h"
#include <stdio.h>
#include <stdlib.h>
#include <stdarg.h>
#include <string.h>
#include <assert.h>
#include <vector>
#include <string>

typedef unsigned char byte;
typedef int glIndex_t;
#define GL_INDEX_TYPE GL_UNSIGNED_INT
#define BIT( num ) ( 1 << ( num ) )

static FILE *out = NULL;

static void Line( const char *fmt, ... ) {
	va_list args;
	va_start( args, fmt );
	vfprintf( out, fmt, args );
	va_end( args );
	fputc( '\n', out );
}

static unsigned FloatBits( float value ) {
	unsigned bits;
	memcpy( &bits, &value, sizeof( bits ) );
	return bits;
}

static unsigned long long DoubleBits( double value ) {
	unsigned long long bits;
	memcpy( &bits, &value, sizeof( bits ) );
	return bits;
}

// ---------------------------------------------------------------------------------------------------------------------------
// the encoder of the recorder (TGlFnv, TGlClientArrays, TGlCallEncoder.FormatBlock and FormatElements)

static const unsigned long long FNV_OFFSET = 0xCBF29CE484222325ULL;
static const unsigned long long FNV_PRIME = 0x00000100000001B3ULL;
static const int MAX_ELEMENTS = 16777216;

static unsigned long long Fnv( unsigned long long hash, const void *data, size_t size ) {
	const byte *p = (const byte *)data;
	for ( size_t i = 0; i < size; i++ ) {
		hash = ( hash ^ p[i] ) * FNV_PRIME;
	}
	return hash;
}

static std::string Block( const void *data, long long size ) {
	char text[64];
	if ( data == NULL ) {
		return "nil";
	}
	if ( size <= 0 || size > 268435456 ) {
		return "ptr";
	}
	sprintf( text, "h:%016llx/%lld", Fnv( FNV_OFFSET, data, (size_t)size ), size );
	return text;
}

static int TypeSize( GLenum type ) {
	switch ( type ) {
	case 0x1400: case 0x1401: return 1;
	case 0x1402: case 0x1403: return 2;
	case 0x1404: case 0x1405: return 4;
	case 0x1406: return 4;
	case 0x140A: return 8;
	}
	return 0;
}

struct arrayState_t {
	bool enabled;
	int size;
	GLenum type;
	int stride;
	const void *data;
};

static arrayState_t vertexArray, colorArray, normalArray, texCoordArrays[8], attribArrays[16];
static int clientUnit = 0;

static arrayState_t *ArrayOf( GLenum array ) {
	switch ( array ) {
	case GL_VERTEX_ARRAY: return &vertexArray;
	case GL_TEXTURE_COORD_ARRAY: return &texCoordArrays[clientUnit];
	case GL_COLOR_ARRAY: return &colorArray;
	case GL_NORMAL_ARRAY: return &normalArray;
	}
	return NULL;
}

static std::string DescribeIndexed( const arrayState_t &state, const unsigned *indexes, int count ) {
	char text[64];
	long long elementBytes = (long long)state.size * TypeSize( state.type );
	if ( state.data == NULL || elementBytes <= 0 || count > MAX_ELEMENTS ) {
		return "unknown";
	}
	long long stride = state.stride > 0 ? state.stride : elementBytes;
	unsigned long long hash = FNV_OFFSET;
	for ( int i = 0; i < count; i++ ) {
		if ( (int)indexes[i] < 0 ) {
			return "unknown";
		}
		hash = Fnv( hash, (const byte *)state.data + (long long)indexes[i] * stride, (size_t)elementBytes );
	}
	sprintf( text, "h:%016llx/%lld", hash, elementBytes * count );
	return text;
}

static std::string Elements( GLsizei count, GLenum type, const void *indices ) {
	if ( indices == NULL ) {
		return "nil";
	}
	int size;
	switch ( type ) {
	case GL_UNSIGNED_BYTE: size = 1; break;
	case GL_UNSIGNED_SHORT: size = 2; break;
	case GL_UNSIGNED_INT: size = 4; break;
	default: return "ptr";
	}
	std::string result = Block( indices, (long long)count * size );
	if ( count <= 0 || result == "ptr" ) {
		return result;
	}
	std::vector<unsigned> list( count );
	for ( int i = 0; i < count; i++ ) {
		if ( size == 1 ) list[i] = ( (const byte *)indices )[i];
		else if ( size == 2 ) list[i] = ( (const unsigned short *)indices )[i];
		else list[i] = ( (const unsigned *)indices )[i];
	}
	// the order of TGlClientArrays.EnabledStates
	struct { const char *name; const arrayState_t *state; } states[2 + 7 + 2 + 16];
	int n = 0;
	static const char *texNames[8] = { "texcoord", "texcoord1", "texcoord2", "texcoord3", "texcoord4", "texcoord5", "texcoord6",
		"texcoord7" };
	static char attribNames[16][16];
	states[n].name = "vertex"; states[n++].state = &vertexArray;
	for ( int i = 0; i < 8; i++ ) { states[n].name = texNames[i]; states[n++].state = &texCoordArrays[i]; }
	states[n].name = "color"; states[n++].state = &colorArray;
	states[n].name = "normal"; states[n++].state = &normalArray;
	for ( int i = 0; i < 16; i++ ) {
		sprintf( attribNames[i], "attrib%d", i );
		states[n].name = attribNames[i]; states[n++].state = &attribArrays[i];
	}
	for ( int i = 0; i < n; i++ ) {
		if ( states[i].state->enabled ) {
			result += ",";
			result += states[i].name;
			result += "=";
			result += DescribeIndexed( *states[i].state, &list[0], count );
		}
	}
	return result;
}

// ---------------------------------------------------------------------------------------------------------------------------
// the qgl* stubs, with the argument kinds of the thunks of DelphiDoom.OpenGl.Recorder.Thunks

static void qglClearDepth( GLclampd depth ) { Line( "glClearDepth(#%016llX)", DoubleBits( depth ) ); }
static void qglColor4f( GLfloat r, GLfloat g, GLfloat b, GLfloat a ) {
	Line( "glColor4f(#%08X,#%08X,#%08X,#%08X)", FloatBits( r ), FloatBits( g ), FloatBits( b ), FloatBits( a ) );
}
static void qglColor3f( GLfloat r, GLfloat g, GLfloat b ) {
	Line( "glColor3f(#%08X,#%08X,#%08X)", FloatBits( r ), FloatBits( g ), FloatBits( b ) );
}
static void qglEnableClientState( GLenum array ) {
	arrayState_t *state = ArrayOf( array );
	if ( state ) state->enabled = true;
	Line( "glEnableClientState($%04X)", array );
}
static void qglDisableClientState( GLenum array ) {
	arrayState_t *state = ArrayOf( array );
	if ( state ) state->enabled = false;
	Line( "glDisableClientState($%04X)", array );
}
static void qglColorMask( GLboolean r, GLboolean g, GLboolean b, GLboolean a ) { Line( "glColorMask(%d,%d,%d,%d)", r, g, b, a ); }
static void qglEnable( GLenum cap ) { Line( "glEnable($%04X)", cap ); }
static void qglDisable( GLenum cap ) { Line( "glDisable($%04X)", cap ); }
static void qglPolygonMode( GLenum face, GLenum mode ) { Line( "glPolygonMode($%04X,$%04X)", face, mode ); }
static void qglDepthMask( GLboolean flag ) { Line( "glDepthMask(%d)", flag ); }
static void qglDepthFunc( GLenum func ) { Line( "glDepthFunc($%04X)", func ); }
static void qglCullFace( GLenum mode ) { Line( "glCullFace($%04X)", mode ); }
static void qglShadeModel( GLenum mode ) { Line( "glShadeModel($%04X)", mode ); }
static void qglScissor( GLint x, GLint y, GLsizei w, GLsizei h ) { Line( "glScissor(%d,%d,%d,%d)", x, y, w, h ); }
static void qglViewport( GLint x, GLint y, GLsizei w, GLsizei h ) { Line( "glViewport(%d,%d,%d,%d)", x, y, w, h ); }
static void qglActiveTextureARB( GLenum texture ) { Line( "glActiveTextureARB($%04X)", texture ); }
static void qglClientActiveTextureARB( GLenum texture ) {
	if ( texture >= GL_TEXTURE0_ARB && texture < GL_TEXTURE0_ARB + 8 ) clientUnit = texture - GL_TEXTURE0_ARB;
	Line( "glClientActiveTextureARB($%04X)", texture );
}
static void qglTexGenf( GLenum coord, GLenum pname, GLfloat param ) {
	Line( "glTexGenf($%04X,$%04X,#%08X)", coord, pname, FloatBits( param ) );
}
static void qglTexGenfv( GLenum coord, GLenum pname, const GLfloat *params ) {
	Line( "glTexGenfv($%04X,$%04X,%s)", coord, pname, Block( params, pname == GL_TEXTURE_GEN_MODE ? 4 : 16 ).c_str() );
}
static void qglTexEnvi( GLenum target, GLenum pname, GLint param ) { Line( "glTexEnvi($%04X,$%04X,%d)", target, pname, param ); }
static void qglBlendFunc( GLenum src, GLenum dst ) { Line( "glBlendFunc($%04X,$%04X)", src, dst ); }
static void qglAlphaFunc( GLenum func, GLclampf ref ) { Line( "glAlphaFunc($%04X,#%08X)", func, FloatBits( ref ) ); }
static void qglMatrixMode( GLenum mode ) { Line( "glMatrixMode($%04X)", mode ); }
static void qglLoadIdentity( void ) { Line( "glLoadIdentity()" ); }
static void qglOrtho( GLdouble l, GLdouble r, GLdouble b, GLdouble t, GLdouble n, GLdouble f ) {
	Line( "glOrtho(#%016llX,#%016llX,#%016llX,#%016llX,#%016llX,#%016llX)", DoubleBits( l ), DoubleBits( r ), DoubleBits( b ),
		DoubleBits( t ), DoubleBits( n ), DoubleBits( f ) );
}
static void qglLoadMatrixf( const GLfloat *m ) { Line( "glLoadMatrixf(%s)", Block( m, 64 ).c_str() ); }
static void qglDepthRange( GLclampd n, GLclampd f ) { Line( "glDepthRange(#%016llX,#%016llX)", DoubleBits( n ), DoubleBits( f ) ); }
static void SetPointer( arrayState_t *state, GLint size, GLenum type, GLsizei stride, const void *pointer ) {
	state->size = size;
	state->type = type;
	state->stride = stride;
	state->data = pointer;
}
static void qglVertexPointer( GLint size, GLenum type, GLsizei stride, const void *pointer ) {
	SetPointer( &vertexArray, size, type, stride, pointer );
	Line( "glVertexPointer(%d,$%04X,%d,%s)", size, type, stride, pointer ? "ptr" : "nil" );
}
static void qglTexCoordPointer( GLint size, GLenum type, GLsizei stride, const void *pointer ) {
	SetPointer( &texCoordArrays[clientUnit], size, type, stride, pointer );
	Line( "glTexCoordPointer(%d,$%04X,%d,%s)", size, type, stride, pointer ? "ptr" : "nil" );
}
static void qglNormalPointer( GLenum type, GLsizei stride, const void *pointer ) {
	SetPointer( &normalArray, 3, type, stride, pointer );
	Line( "glNormalPointer($%04X,%d,%s)", type, stride, pointer ? "ptr" : "nil" );
}
static void qglVertexAttribPointerARB( GLuint index, GLint size, GLenum type, GLboolean normalized, GLsizei stride,
		const void *pointer ) {
	if ( index < 16 ) SetPointer( &attribArrays[index], size, type, stride, pointer );
	Line( "glVertexAttribPointerARB(%u,%d,$%04X,%d,%d,%s)", index, size, type, normalized, stride, pointer ? "ptr" : "nil" );
}
static void qglEnableVertexAttribArrayARB( GLuint index ) {
	if ( index < 16 ) attribArrays[index].enabled = true;
	Line( "glEnableVertexAttribArrayARB(%u)", index );
}
static void qglDisableVertexAttribArrayARB( GLuint index ) {
	if ( index < 16 ) attribArrays[index].enabled = false;
	Line( "glDisableVertexAttribArrayARB(%u)", index );
}
static void qglDrawElements( GLenum mode, GLsizei count, GLenum type, const void *indices ) {
	Line( "glDrawElements($%04X,%d,$%04X,%s)", mode, count, type, Elements( count, type, indices ).c_str() );
}
static void qglPolygonOffset( GLfloat factor, GLfloat units ) {
	Line( "glPolygonOffset(#%08X,#%08X)", FloatBits( factor ), FloatBits( units ) );
}
static void qglStencilFunc( GLenum func, GLint ref, GLuint mask ) { Line( "glStencilFunc($%04X,%d,%u)", func, ref, mask ); }
static void qglStencilMask( GLuint mask ) { Line( "glStencilMask(%u)", mask ); }
static void qglClearStencil( GLint s ) { Line( "glClearStencil(%d)", s ); }
static void qglClear( GLbitfield mask ) { Line( "glClear(%u)", mask ); }
static void qglClearColor( GLclampf r, GLclampf g, GLclampf b, GLclampf a ) {
	Line( "glClearColor(#%08X,#%08X,#%08X,#%08X)", FloatBits( r ), FloatBits( g ), FloatBits( b ), FloatBits( a ) );
}
static void qglColor4fv( const GLfloat *v ) { Line( "glColor4fv(%s)", Block( v, 16 ).c_str() ); }
static void qglTexCoord2f( GLfloat s, GLfloat t ) { Line( "glTexCoord2f(#%08X,#%08X)", FloatBits( s ), FloatBits( t ) ); }
static void qglBindTexture( GLenum target, GLuint texture ) { Line( "glBindTexture($%04X,%u)", target, texture ); }
static void qglDrawBuffer( GLenum mode ) { Line( "glDrawBuffer($%04X)", mode ); }
static void qglFinish( void ) { Line( "glFinish()" ); }
static void qglBindProgramARB( GLenum target, GLuint program ) { Line( "glBindProgramARB($%04X,%u)", target, program ); }
static void qglPrioritizeTextures( GLsizei n, const GLuint *textures, const GLclampf *priorities ) {
	Line( "glPrioritizeTextures(%d)", n );
}
static void qglStencilOp( GLenum fail, GLenum zfail, GLenum zpass ) { Line( "glStencilOp($%04X,$%04X,$%04X)", fail, zfail, zpass ); }
static void qglProgramEnvParameter4fvARB( GLenum target, GLuint index, const GLfloat *params ) {
	Line( "glProgramEnvParameter4fvARB($%04X,%u,%s)", target, index, Block( params, 16 ).c_str() );
}
static void qglDepthBoundsEXT( GLclampd zmin, GLclampd zmax ) {
	Line( "glDepthBoundsEXT(#%016llX,#%016llX)", DoubleBits( zmin ), DoubleBits( zmax ) );
}
static void qglColorPointer( GLint size, GLenum type, GLsizei stride, const void *pointer ) {
	SetPointer( &colorArray, size, type, stride, pointer );
	Line( "glColorPointer(%d,$%04X,%d,%s)", size, type, stride, pointer ? "ptr" : "nil" );
}

// ---------------------------------------------------------------------------------------------------------------------------
// the engine around the cut code

struct harnessError_t { int dummy; };

static void Trimmed( char *text ) {
	size_t length = strlen( text );
	while ( length > 0 && ( text[length - 1] == '\n' || text[length - 1] == '\r' ) ) {
		text[--length] = 0;
	}
}

struct fakeCommon_t {
	void Printf( const char *fmt, ... ) {}
	void Warning( const char *fmt, ... ) {
		char text[1024];
		va_list args;
		va_start( args, fmt );
		vsnprintf( text, sizeof( text ), fmt, args );
		va_end( args );
		Trimmed( text );
		Line( "WARNING %s", text );
	}
	void Error( const char *fmt, ... ) {
		char text[1024];
		va_list args;
		va_start( args, fmt );
		vsnprintf( text, sizeof( text ), fmt, args );
		va_end( args );
		Trimmed( text );
		Line( "ERROR %s", text );
		harnessError_t error = { 0 };
		throw error;
	}
	void FatalError( const char *fmt, ... ) {
		char text[1024];
		va_list args;
		va_start( args, fmt );
		vsnprintf( text, sizeof( text ), fmt, args );
		va_end( args );
		Trimmed( text );
		Line( "ERROR %s", text );
		harnessError_t error = { 0 };
		throw error;
	}
};
static fakeCommon_t commonObject;
static fakeCommon_t *common = &commonObject;

// a cvar of the renderer: GetFloat is atof, GetInteger (int)GetFloat, GetBool GetInteger != 0, as idInternalCVar::UpdateValue
// gives them for these strings
struct fakeCVar_t {
	const char *name;
	char value[64];
	float GetFloat( void ) const { return (float)atof( value ); }
	int GetInteger( void ) const { return (int)GetFloat(); }
	bool GetBool( void ) const { return GetInteger() != 0; }
	const char *GetString( void ) const { return value; }
};
static fakeCVar_t r_useStateCaching = { "r_useStateCaching", "1" };
static fakeCVar_t r_useScissor = { "r_useScissor", "1" };
static fakeCVar_t r_useIndexBuffers = { "r_useIndexBuffers", "0" };
static fakeCVar_t r_singleTriangle = { "r_singleTriangle", "0" };
static fakeCVar_t r_shadows = { "r_shadows", "1" };
static fakeCVar_t r_useExternalShadows = { "r_useExternalShadows", "1" };
static fakeCVar_t r_showShadows = { "r_showShadows", "0" };
static fakeCVar_t r_shadowPolygonFactor = { "r_shadowPolygonFactor", "0" };
static fakeCVar_t r_shadowPolygonOffset = { "r_shadowPolygonOffset", "-1" };
static fakeCVar_t r_useDepthBoundsTest = { "r_useDepthBoundsTest", "1" };
static fakeCVar_t r_useShadowVertexProgram = { "r_useShadowVertexProgram", "1" };
static fakeCVar_t r_useTwoSidedStencil = { "r_useTwoSidedStencil", "1" };
static fakeCVar_t r_skipTranslucent = { "r_skipTranslucent", "0" };
static fakeCVar_t r_lightScale = { "r_lightScale", "2" };
static fakeCVar_t r_skipInteractions = { "r_skipInteractions", "0" };
static fakeCVar_t r_skipDiffuse = { "r_skipDiffuse", "0" };
static fakeCVar_t r_skipSpecular = { "r_skipSpecular", "0" };
static fakeCVar_t r_skipBump = { "r_skipBump", "0" };
static fakeCVar_t r_testARBProgram = { "r_testARBProgram", "0" };
static fakeCVar_t com_purgeAll = { "com_purgeAll", "0" };
static fakeCVar_t *cvars[] = { &r_useStateCaching, &r_useScissor, &r_singleTriangle, &r_shadows, &r_useExternalShadows,
	&r_showShadows, &r_shadowPolygonFactor, &r_shadowPolygonOffset, &r_useDepthBoundsTest, &r_useShadowVertexProgram,
	&r_useTwoSidedStencil, &r_skipTranslucent, &r_lightScale, &r_skipInteractions, &r_skipDiffuse, &r_skipSpecular, &r_skipBump,
	&r_testARBProgram, NULL };

struct fakeGlConfig_t {
	int vidWidth, vidHeight;
	int maxTextureUnits, maxTextureImageUnits;
	bool texture3DAvailable, cubeMapAvailable;
	int stencilBits;
	bool depthBoundsTestAvailable;
};
static fakeGlConfig_t glConfig = { 640, 480, 4, 16, true, true, 8, false };

static void RB_LogComment( const char *comment, ... ) {
	// tr.logFile is NULL unless r_logFile is set: the original writes nothing
}

@@IMAGE_TYPES@@

class idImage;

// no scenario has a cinematic or a mega texture (the members stay NULL)
class idCinematic {};
class idMegaTexture {};

@@MATERIAL_TYPES@@

class idVec2 {
public:
	float x, y;
	float *ToFloatPtr( void ) { return &x; }
	const float *ToFloatPtr( void ) const { return &x; }
};

class idVec3 {
public:
	float x, y, z;
	float operator[]( int index ) const { return ( &x )[index]; }
	float &operator[]( int index ) { return ( &x )[index]; }
	float *ToFloatPtr( void ) { return &x; }
	const float *ToFloatPtr( void ) const { return &x; }
};

class idVec4 {
public:
	float x, y, z, w;
	float operator[]( int index ) const { return ( &x )[index]; }
	float &operator[]( int index ) { return ( &x )[index]; }
	idVec3 &ToVec3( void ) { return *reinterpret_cast<idVec3 *>( this ); }
	float *ToFloatPtr( void ) { return &x; }
	const float *ToFloatPtr( void ) const { return &x; }
};

class idPlane {
public:
	float a, b, c, d;
	float operator[]( int index ) const { return ( &a )[index]; }
	float &operator[]( int index ) { return ( &a )[index]; }
	float *ToFloatPtr( void ) { return &a; }
	const float *ToFloatPtr( void ) const { return &a; }
};

#define VectorSubtract( a, b, c )	((c)[0]=(a)[0]-(b)[0],(c)[1]=(a)[1]-(b)[1],(c)[2]=(a)[2]-(b)[2])
#define DotProduct( a, b)			((a)[0]*(b)[0]+(a)[1]*(b)[1]+(a)[2]*(b)[2])

class idDrawVert {
public:
	idVec3 xyz;
	idVec2 st;
	idVec3 normal;
	idVec3 tangents[2];
	byte color[4];
};
typedef char drawVertSize_t[sizeof( idDrawVert ) == 60 ? 1 : -1];

typedef struct shadowCache_s {
	idVec4 xyz;
} shadowCache_t;
typedef char shadowCacheSize_t[sizeof( shadowCache_t ) == 16 ? 1 : -1];

#define VPCALL
class idSIMD_Generic {
public:
	int VPCALL CreateVertexProgramShadowCache( idVec4 *vertexCache, const idDrawVert *verts, const int numVerts );
};
static idSIMD_Generic simdObject;
static idSIMD_Generic *SIMDProcessor = &simdObject;
#define _alloca16( size ) _alloca( size )

struct fakeStr_t {
	char text[128];
	const char *c_str( void ) const { return text; }
};

class idImage {
public:
	static const GLuint TEXTURE_NOT_LOADED = 0xFFFFFFFF;
	fakeStr_t imgName;
	GLuint texnum;
	textureType_t type;
	idImage *partialImage;
	idImage *cacheUsagePrev, *cacheUsageNext;
	bool backgroundLoadInProgress;
	int frameUsed;
	int bindCount;
	void Bind();
	void StartBackgroundImageLoad( void ) {}
	void ActuallyLoadImage( bool checkForPrecompressed, bool fromBackEnd ) {
		common->Error( "idImage::ActuallyLoadImage: %s is not loaded", imgName.c_str() );
	}
};

class idImageManager {
public:
	idImage cacheLRU;
	idImage *ambientNormalMap;
	idImage *normalCubeMapImage;
	idImage *specularTableImage;
	idImage *specular2DTableImage;
	idImage *blackImage;
	idImage *flatNormalMap;
	void BindNull();
};
static idImageManager imageManagerObject;
static idImageManager *globalImages = &imageManagerObject;

struct vertCache_t {
	void *pointer;
};

// the caches are blocks of the frame, kept until the end
class idVertexCache {
public:
	std::vector<vertCache_t *> blocks;
	void Alloc( void *data, int size, vertCache_t **buffer, bool indexBuffer = false ) {
		vertCache_t *block = new vertCache_t;
		block->pointer = malloc( size );
		memcpy( block->pointer, data, size );
		blocks.push_back( block );
		*buffer = block;
	}
	void *Position( vertCache_t *buffer ) {
		if ( buffer == NULL ) {
			common->FatalError( "idVertexCache::Position: bad vertCache_t" );
		}
		return buffer->pointer;
	}
	void UnbindIndex( void ) { Line( "UNBINDINDEX" ); }
};
static idVertexCache vertexCache;

const int SHADOW_CAP_INFINITE = 64;

struct srfTriangles_t {
	int numVerts;
	idDrawVert *verts;
	int numIndexes;
	glIndex_t *indexes;
	vertCache_t *ambientCache;
	vertCache_t *indexCache;
	int numShadowIndexesNoFrontCaps;
	int numShadowIndexesNoCaps;
	int shadowCapPlaneBits;
	shadowCache_t *shadowVertexes;
	vertCache_t *shadowCache;
	srfTriangles_t *ambientSurface;
};

class idMaterial {
public:
	char name[128];
	bool ambientLight, fogLight, blendLight;
	int numStages;
	shaderStage_t *stages;
	const char *GetName( void ) const { return name; }
	bool IsAmbientLight( void ) const { return ambientLight; }
	bool IsFogLight( void ) const { return fogLight; }
	bool IsBlendLight( void ) const { return blendLight; }
	int GetNumStages( void ) const { return numStages; }
	const shaderStage_t *GetStage( const int index ) const { return &stages[index]; }
};

struct viewEntity_t {
	viewEntity_t *next;
	bool weaponDepthHack;
	float modelDepthHack;
	float modelMatrix[16];
	float modelViewMatrix[16];
};

@@TRLOCAL_TYPES@@

static const int DSF_VIEW_INSIDE_SHADOW = 1;

struct drawSurf_t {
	const srfTriangles_t *geo;
	const viewEntity_t *space;
	const idMaterial *material;
	const float *shaderRegisters;
	const drawSurf_t *nextOnLight;
	idScreenRect scissorRect;
	int dsFlags;
};

@@INTERACTION_TYPES@@

struct viewLight_t {
	viewLight_t *next;
	idScreenRect scissorRect;
	bool viewInsideLight;
	int viewSeesShadowPlaneBits;
	idVec3 globalLightOrigin;
	idPlane lightProject[4];
	const idMaterial *lightShader;
	const float *shaderRegisters;
	idImage *falloffImage;
	const drawSurf_t *globalShadows;
	const drawSurf_t *localInteractions;
	const drawSurf_t *localShadows;
	const drawSurf_t *globalInteractions;
	const drawSurf_t *translucentInteractions;
};

struct fakeRenderView_t {
	idVec3 vieworg;
};

struct viewDef_t {
	viewEntity_t *viewEntitys;
	viewLight_t *viewLights;
	idScreenRect viewport;
	idScreenRect scissor;
	float projectionMatrix[16];
	bool isMirror;
	fakeRenderView_t renderView;
};

struct backEndState_t {
	int frameCount;
	const viewDef_t *viewDef;
	backEndCounters_t pc;
	const viewEntity_t *currentSpace;
	idScreenRect currentScissor;
	viewLight_t *vLight;
	int depthFunc;
	float lightScale;
	float overBright;
	float lightTextureMatrix[16];
	glstate_t glState;
};
static backEndState_t backEnd;

struct fakeRenderSystem_t {
	void *logFile;
	bool backEndRendererHasVertexPrograms;
	int stencilIncr, stencilDecr;
	float backEndRendererMaxLight;
};
static fakeRenderSystem_t tr = { NULL, true, GL_INCR_WRAP_EXT, GL_DECR_WRAP_EXT, 999 };

void GL_SelectTexture( int unit );
void GL_TexEnv( int env );
void GL_Cull( int cullType );
void GL_State( int stateBits );
void RB_SetDefaultGLState( void );
void R_GlobalPointToLocal( const float modelMatrix[16], const idVec3 &in, idVec3 &out );
void R_GlobalPlaneToLocal( const float modelMatrix[16], const idPlane &in, idPlane &out );
void myGlMultMatrix( const float a[16], const float b[16], float out[16] );
void RB_DrawElementsWithCounters( const srfTriangles_t *tri );
void RB_DrawShadowElementsWithCounters( const srfTriangles_t *tri, int numIndexes );
void RB_RenderDrawSurfChainWithFunction( const drawSurf_t *drawSurfs, void (*triFunc_)( const drawSurf_t *) );
void RB_StencilShadowPass( const drawSurf_t *drawSurfs );
void RB_BakeTextureMatrixIntoTexgen( idPlane lightProject[3], const float *textureMatrix );
void RB_CreateSingleDrawInteractions( const drawSurf_t *surf, void (*DrawInteraction)(const drawInteraction_t *) );

@@TRMAIN@@

@@IMAGES@@

@@TRBACKEND@@

@@TRRENDER@@

@@TRLIGHT@@

@@SIMD@@

@@DRAWCOMMON@@

@@DRAWARB2@@

// ---------------------------------------------------------------------------------------------------------------------------
// the scenario: everything stays allocated until the end

struct scnMaterial_t {
	idMaterial material;
	std::vector<shaderStage_t> stages;
};

struct scnShadow_t {
	int list;		// 0 global, 1 local
	int space;
	idScreenRect scissor;
	int dsFlags;
	int capBits, noCaps, noFrontCaps;
	int cache;		// 0 none, 1 vertex program, 2 private
	std::vector<glIndex_t> indexes;
	std::vector<idDrawVert> verts;
	std::vector<shadowCache_t> shadowVerts;
};

struct scnLit_t {
	int list;		// 0 local, 1 global, 2 translucent
	int space;
	int material;
	idScreenRect scissor;
	int cache;		// -2 none, -1 its own vertexes, n the vertexes of the lit surface n of the view
	std::vector<float> registers;
	std::vector<glIndex_t> indexes;
	std::vector<idDrawVert> verts;
};

struct scnLight_t {
	int material;
	bool insideLight;
	int seesBits;
	idScreenRect scissor;
	idVec3 origin;
	idImage *falloff;
	idPlane lightProject[4];
	std::vector<float> registers;
	std::vector<scnShadow_t> shadows;
	std::vector<int> lits;
};

static std::vector<idImage *> images;
static std::vector<scnMaterial_t *> materials;
static idScreenRect viewport, viewScissor;
static bool mirror = false;
static float projection[16];
static idVec3 eye;
static std::vector<viewEntity_t> spaces;
static std::vector<scnLight_t> lights;
static std::vector<scnLit_t> lits;

static char *Next( char **cursor ) {
	char *p = *cursor;
	while ( *p == ' ' || *p == '\t' ) p++;
	if ( *p == 0 ) {
		*cursor = p;
		return NULL;
	}
	char *start = p;
	while ( *p && *p != ' ' && *p != '\t' ) p++;
	if ( *p ) *p++ = 0;
	*cursor = p;
	return start;
}

static char *Need( char **cursor ) {
	char *token = Next( cursor );
	if ( token == NULL ) {
		fprintf( stderr, "missing argument\n" );
		exit( 3 );
	}
	return token;
}

static int Int( char **cursor ) { return (int)strtol( Need( cursor ), NULL, 0 ); }

static float Float( char **cursor ) {
	char *token = Need( cursor );
	if ( token[0] == '#' ) {
		unsigned bits = (unsigned)strtoul( token + 1, NULL, 16 );
		float value;
		memcpy( &value, &bits, sizeof( value ) );
		return value;
	}
	return strtof( token, NULL );
}

static idScreenRect Rect( char **cursor ) {
	idScreenRect rect;
	memset( &rect, 0, sizeof( rect ) );
	rect.x1 = (short)Int( cursor );
	rect.y1 = (short)Int( cursor );
	rect.x2 = (short)Int( cursor );
	rect.y2 = (short)Int( cursor );
	return rect;
}

static void Matrix( char **cursor, float m[16] ) {
	for ( int i = 0; i < 16; i++ ) m[i] = Float( cursor );
}

static int FindMaterial( const char *name ) {
	for ( size_t i = 0; i < materials.size(); i++ ) {
		if ( !strcmp( materials[i]->material.name, name ) ) return (int)i;
	}
	fprintf( stderr, "unknown material %s\n", name );
	exit( 3 );
}

static idImage *FindImage( const char *name ) {
	if ( !strcmp( name, "-" ) ) return NULL;
	for ( size_t i = 0; i < images.size(); i++ ) {
		if ( !strcmp( images[i]->imgName.text, name ) ) return images[i];
	}
	fprintf( stderr, "unknown image %s\n", name );
	exit( 3 );
}

static void Floats( char **cursor, std::vector<float> &values ) {
	char *token;
	while ( ( token = Next( cursor ) ) != NULL ) {
		char *p = token;
		values.push_back( Float( &p ) );
	}
}

static void Indexes( char **cursor, std::vector<glIndex_t> &values ) {
	char *token;
	while ( ( token = Next( cursor ) ) != NULL ) {
		values.push_back( (glIndex_t)strtol( token, NULL, 0 ) );
	}
}

static scnShadow_t &LastShadow( void ) {
	if ( lights.empty() || lights.back().shadows.empty() ) {
		fprintf( stderr, "no shadow\n" );
		exit( 3 );
	}
	return lights.back().shadows.back();
}

static scnLit_t &LastLit( void ) {
	if ( lits.empty() ) {
		fprintf( stderr, "no lit surface\n" );
		exit( 3 );
	}
	return lits.back();
}

static void DrawInteractions( void ) {
	viewDef_t *def = new viewDef_t;
	memset( def, 0, sizeof( *def ) );
	viewEntity_t *ents = new viewEntity_t[spaces.empty() ? 1 : spaces.size()];
	for ( size_t i = 0; i < spaces.size(); i++ ) {
		ents[i] = spaces[i];
		ents[i].next = i + 1 < spaces.size() ? &ents[i + 1] : NULL;
	}
	// the lit surfaces of the view: their vertexes in the vertex cache (one block for the surfaces that share them)
	std::vector<vertCache_t *> litCaches( lits.size(), (vertCache_t *)NULL );
	std::vector<drawSurf_t *> litSurfs( lits.size(), (drawSurf_t *)NULL );
	for ( size_t i = 0; i < lits.size(); i++ ) {
		const scnLit_t &l = lits[i];
		srfTriangles_t *tri = new srfTriangles_t;
		memset( tri, 0, sizeof( *tri ) );
		const scnLit_t &owner = l.cache >= 0 ? lits[l.cache] : l;
		tri->numVerts = (int)owner.verts.size();
		tri->verts = owner.verts.empty() ? NULL : const_cast<idDrawVert *>( &owner.verts[0] );
		if ( l.cache == -1 ) {
			if ( tri->numVerts > 0 ) {
				vertexCache.Alloc( tri->verts, tri->numVerts * (int)sizeof( idDrawVert ), &litCaches[i] );
			}
		} else if ( l.cache >= 0 ) {
			litCaches[i] = litCaches[l.cache];
		}
		tri->ambientCache = litCaches[i];
		tri->numIndexes = (int)l.indexes.size();
		tri->indexes = l.indexes.empty() ? NULL : const_cast<glIndex_t *>( &l.indexes[0] );
		drawSurf_t *surf = new drawSurf_t;
		memset( surf, 0, sizeof( *surf ) );
		surf->geo = tri;
		surf->space = &ents[l.space];
		surf->material = &materials[l.material]->material;
		surf->shaderRegisters = l.registers.empty() ? NULL : &l.registers[0];
		surf->scissorRect = l.scissor;
		litSurfs[i] = surf;
	}
	viewLight_t *built = new viewLight_t[lights.empty() ? 1 : lights.size()];
	for ( size_t i = 0; i < lights.size(); i++ ) {
		const scnLight_t &l = lights[i];
		viewLight_t &v = built[i];
		memset( &v, 0, sizeof( v ) );
		v.next = i + 1 < lights.size() ? &built[i + 1] : NULL;
		v.lightShader = &materials[l.material]->material;
		v.shaderRegisters = l.registers.empty() ? NULL : &l.registers[0];
		v.falloffImage = l.falloff;
		v.scissorRect = l.scissor;
		v.viewInsideLight = l.insideLight;
		v.viewSeesShadowPlaneBits = l.seesBits;
		v.globalLightOrigin = l.origin;
		for ( int j = 0; j < 4; j++ ) v.lightProject[j] = l.lightProject[j];
		// the three chains of the interactions in the order of the scenario
		const drawSurf_t **firstLit[3] = { &v.localInteractions, &v.globalInteractions, &v.translucentInteractions };
		drawSurf_t *lastLit[3] = { NULL, NULL, NULL };
		for ( size_t j = 0; j < l.lits.size(); j++ ) {
			drawSurf_t *surf = litSurfs[l.lits[j]];
			int list = lits[l.lits[j]].list;
			if ( lastLit[list] ) {
				lastLit[list]->nextOnLight = surf;
			} else {
				*firstLit[list] = surf;
			}
			lastLit[list] = surf;
		}
		// the two shadow chains in the order of the scenario
		drawSurf_t *last[2] = { NULL, NULL };
		for ( size_t j = 0; j < l.shadows.size(); j++ ) {
			const scnShadow_t &s = l.shadows[j];
			srfTriangles_t *tri = new srfTriangles_t;
			memset( tri, 0, sizeof( *tri ) );
			tri->numIndexes = (int)s.indexes.size();
			tri->indexes = s.indexes.empty() ? NULL : const_cast<glIndex_t *>( &s.indexes[0] );
			tri->numShadowIndexesNoCaps = s.noCaps;
			tri->numShadowIndexesNoFrontCaps = s.noFrontCaps;
			tri->shadowCapPlaneBits = s.capBits;
			if ( s.cache == 1 ) {
				tri->numVerts = (int)s.verts.size();
				tri->verts = s.verts.empty() ? NULL : const_cast<idDrawVert *>( &s.verts[0] );
				R_CreateVertexProgramShadowCache( tri );
			} else if ( s.cache == 2 ) {
				tri->numVerts = (int)s.shadowVerts.size();
				tri->shadowVertexes = s.shadowVerts.empty() ? NULL : const_cast<shadowCache_t *>( &s.shadowVerts[0] );
				R_CreatePrivateShadowCache( tri );
			}
			drawSurf_t *surf = new drawSurf_t;
			memset( surf, 0, sizeof( *surf ) );
			surf->geo = tri;
			surf->space = &ents[s.space];
			surf->scissorRect = s.scissor;
			surf->dsFlags = s.dsFlags;
			if ( last[s.list] ) {
				last[s.list]->nextOnLight = surf;
			} else if ( s.list == 0 ) {
				v.globalShadows = surf;
			} else {
				v.localShadows = surf;
			}
			last[s.list] = surf;
		}
	}
	def->viewEntitys = spaces.empty() ? NULL : &ents[0];
	def->viewLights = lights.empty() ? NULL : &built[0];
	def->viewport = viewport;
	def->scissor = viewScissor;
	memcpy( def->projectionMatrix, projection, sizeof( projection ) );
	def->isMirror = mirror;
	def->renderView.vieworg = eye;
	// as RB_STD_DrawView leaves the backend before the light loop: RB_DetermineLightScale and RB_BeginDrawingView before it
	// (no space, the scissor of the view), GLS_DEPTHFUNC_EQUAL
	backEnd.viewDef = def;
	backEnd.currentSpace = NULL;
	backEnd.currentScissor = viewScissor;
	backEnd.depthFunc = GLS_DEPTHFUNC_EQUAL;
	RB_DetermineLightScale();
	RB_ARB2_DrawInteractions();
}

static void Run( char *line ) {
	char *cursor = line;
	char *command = Need( &cursor );
	if ( !strcmp( command, "config" ) ) {
		char *token;
		while ( ( token = Next( &cursor ) ) != NULL ) {
			char *value = strchr( token, '=' );
			if ( value == NULL ) exit( 3 );
			*value++ = 0;
			int number = (int)strtol( value, NULL, 0 );
			if ( !strcmp( token, "units" ) ) glConfig.maxTextureUnits = number;
			else if ( !strcmp( token, "imageunits" ) ) glConfig.maxTextureImageUnits = number;
			else if ( !strcmp( token, "stencil" ) ) glConfig.stencilBits = number;
			else if ( !strcmp( token, "depthbounds" ) ) glConfig.depthBoundsTestAvailable = number != 0;
			else if ( !strcmp( token, "wrap" ) ) {
				// R_CheckPortableExtensions: EXT_stencil_wrap
				tr.stencilIncr = number ? GL_INCR_WRAP_EXT : GL_INCR;
				tr.stencilDecr = number ? GL_DECR_WRAP_EXT : GL_DECR;
			}
			else exit( 3 );
		}
	} else if ( !strcmp( command, "cvar" ) ) {
		char *name = Need( &cursor );
		while ( *cursor == ' ' ) cursor++;
		for ( int i = 0; cvars[i]; i++ ) {
			if ( !strcmp( cvars[i]->name, name ) ) {
				strncpy( cvars[i]->value, cursor, sizeof( cvars[i]->value ) - 1 );
				return;
			}
		}
		fprintf( stderr, "unknown cvar %s\n", name );
		exit( 3 );
	} else if ( !strcmp( command, "image" ) ) {
		idImage *image = new idImage;
		memset( image, 0, sizeof( *image ) );
		strncpy( image->imgName.text, Need( &cursor ), sizeof( image->imgName.text ) - 1 );
		image->type = (textureType_t)Int( &cursor );
		image->texnum = (GLuint)Int( &cursor );
		images.push_back( image );
		if ( !strcmp( image->imgName.text, "_ambient" ) ) globalImages->ambientNormalMap = image;
		if ( !strcmp( image->imgName.text, "_normalCubeMap" ) ) globalImages->normalCubeMapImage = image;
		if ( !strcmp( image->imgName.text, "_specularTable" ) ) globalImages->specularTableImage = image;
		if ( !strcmp( image->imgName.text, "_specular2DTable" ) ) globalImages->specular2DTableImage = image;
		if ( !strcmp( image->imgName.text, "_black" ) ) globalImages->blackImage = image;
		if ( !strcmp( image->imgName.text, "_flat" ) ) globalImages->flatNormalMap = image;
	} else if ( !strcmp( command, "material" ) ) {
		scnMaterial_t *m = new scnMaterial_t;
		memset( &m->material, 0, sizeof( m->material ) );
		strncpy( m->material.name, Need( &cursor ), sizeof( m->material.name ) - 1 );
		m->material.ambientLight = Int( &cursor ) != 0;
		m->material.fogLight = Int( &cursor ) != 0;
		m->material.blendLight = Int( &cursor ) != 0;
		materials.push_back( m );
	} else if ( !strcmp( command, "stage" ) ) {
		if ( materials.empty() ) exit( 3 );
		scnMaterial_t *m = materials.back();
		shaderStage_t stage;
		memset( &stage, 0, sizeof( stage ) );
		stage.conditionRegister = Int( &cursor );
		stage.lighting = (stageLighting_t)Int( &cursor );
		stage.vertexColor = (stageVertexColor_t)Int( &cursor );
		for ( int i = 0; i < 4; i++ ) stage.color.registers[i] = Int( &cursor );
		stage.texture.image = FindImage( Need( &cursor ) );
		stage.texture.hasMatrix = Int( &cursor ) != 0;
		for ( int i = 0; i < 2; i++ ) for ( int j = 0; j < 3; j++ ) stage.texture.matrix[i][j] = Int( &cursor );
		m->stages.push_back( stage );
		m->material.numStages = (int)m->stages.size();
		m->material.stages = &m->stages[0];
	} else if ( !strcmp( command, "view" ) ) {
		viewport = Rect( &cursor );
		viewScissor = Rect( &cursor );
		mirror = Int( &cursor ) != 0;
		spaces.clear();
		lights.clear();
		lits.clear();
		memset( projection, 0, sizeof( projection ) );
		memset( &eye, 0, sizeof( eye ) );
	} else if ( !strcmp( command, "projection" ) ) {
		Matrix( &cursor, projection );
	} else if ( !strcmp( command, "eye" ) ) {
		eye.x = Float( &cursor );
		eye.y = Float( &cursor );
		eye.z = Float( &cursor );
	} else if ( !strcmp( command, "space" ) ) {
		viewEntity_t space;
		memset( &space, 0, sizeof( space ) );
		space.weaponDepthHack = Int( &cursor ) != 0;
		space.modelDepthHack = Float( &cursor );
		Matrix( &cursor, space.modelMatrix );
		Matrix( &cursor, space.modelViewMatrix );
		spaces.push_back( space );
	} else if ( !strcmp( command, "light" ) ) {
		scnLight_t light;
		light.material = FindMaterial( Need( &cursor ) );
		light.insideLight = Int( &cursor ) != 0;
		light.seesBits = Int( &cursor );
		light.scissor = Rect( &cursor );
		light.origin.x = Float( &cursor );
		light.origin.y = Float( &cursor );
		light.origin.z = Float( &cursor );
		light.falloff = FindImage( Need( &cursor ) );
		memset( light.lightProject, 0, sizeof( light.lightProject ) );
		Floats( &cursor, light.registers );
		lights.push_back( light );
	} else if ( !strcmp( command, "lightproject" ) ) {
		if ( lights.empty() ) exit( 3 );
		for ( int j = 0; j < 4; j++ ) for ( int i = 0; i < 4; i++ ) lights.back().lightProject[j][i] = Float( &cursor );
	} else if ( !strcmp( command, "lit" ) ) {
		if ( lights.empty() ) exit( 3 );
		scnLit_t lit;
		char *list = Need( &cursor );
		lit.list = !strcmp( list, "local" ) ? 0 : !strcmp( list, "global" ) ? 1 : 2;
		lit.space = Int( &cursor );
		lit.material = FindMaterial( Need( &cursor ) );
		lit.scissor = Rect( &cursor );
		char *cache = Need( &cursor );
		lit.cache = !strcmp( cache, "none" ) ? -2 : !strcmp( cache, "new" ) ? -1 : (int)strtol( cache, NULL, 0 );
		if ( lit.cache >= (int)lits.size() ) exit( 3 );
		lits.push_back( lit );
		lights.back().lits.push_back( (int)lits.size() - 1 );
	} else if ( !strcmp( command, "litregs" ) ) {
		Floats( &cursor, LastLit().registers );
	} else if ( !strcmp( command, "litidx" ) ) {
		Indexes( &cursor, LastLit().indexes );
	} else if ( !strcmp( command, "litvert" ) ) {
		idDrawVert v;
		memset( &v, 0, sizeof( v ) );
		v.xyz.x = Float( &cursor );
		v.xyz.y = Float( &cursor );
		v.xyz.z = Float( &cursor );
		v.st.x = Float( &cursor );
		v.st.y = Float( &cursor );
		v.normal.x = Float( &cursor );
		v.normal.y = Float( &cursor );
		v.normal.z = Float( &cursor );
		for ( int i = 0; i < 2; i++ ) {
			v.tangents[i].x = Float( &cursor );
			v.tangents[i].y = Float( &cursor );
			v.tangents[i].z = Float( &cursor );
		}
		for ( int i = 0; i < 4; i++ ) v.color[i] = (byte)Int( &cursor );
		LastLit().verts.push_back( v );
	} else if ( !strcmp( command, "shadow" ) ) {
		if ( lights.empty() ) exit( 3 );
		scnShadow_t shadow;
		char *list = Need( &cursor );
		shadow.list = !strcmp( list, "local" ) ? 1 : 0;
		shadow.space = Int( &cursor );
		shadow.scissor = Rect( &cursor );
		shadow.scissor.zmin = Float( &cursor );
		shadow.scissor.zmax = Float( &cursor );
		shadow.dsFlags = Int( &cursor ) ? DSF_VIEW_INSIDE_SHADOW : 0;
		shadow.capBits = Int( &cursor );
		shadow.noCaps = Int( &cursor );
		shadow.noFrontCaps = Int( &cursor );
		char *cache = Need( &cursor );
		shadow.cache = !strcmp( cache, "vp" ) ? 1 : !strcmp( cache, "private" ) ? 2 : 0;
		lights.back().shadows.push_back( shadow );
	} else if ( !strcmp( command, "shidx" ) ) {
		Indexes( &cursor, LastShadow().indexes );
	} else if ( !strcmp( command, "shvert" ) ) {
		idDrawVert v;
		memset( &v, 0, sizeof( v ) );
		v.xyz.x = Float( &cursor );
		v.xyz.y = Float( &cursor );
		v.xyz.z = Float( &cursor );
		LastShadow().verts.push_back( v );
	} else if ( !strcmp( command, "shsvert" ) ) {
		shadowCache_t v;
		v.xyz.x = Float( &cursor );
		v.xyz.y = Float( &cursor );
		v.xyz.z = Float( &cursor );
		v.xyz.w = Float( &cursor );
		LastShadow().shadowVerts.push_back( v );
	} else if ( !strcmp( command, "draw" ) ) {
		DrawInteractions();
	} else if ( !strcmp( command, "default" ) ) {
		RB_SetDefaultGLState();
	} else if ( !strcmp( command, "dump" ) ) {
		const glstate_t &s = backEnd.glState;
		Line( "STATE tmu=%d bits=%08X types=%d,%d,%d,%d,%d,%d,%d,%d", s.currenttmu, (unsigned)s.glStateBits,
			s.tmu[0].textureType, s.tmu[1].textureType, s.tmu[2].textureType, s.tmu[3].textureType, s.tmu[4].textureType,
			s.tmu[5].textureType, s.tmu[6].textureType, s.tmu[7].textureType );
	} else {
		fprintf( stderr, "unknown command: %s\n", command );
		exit( 3 );
	}
}

int main( int argc, char **argv ) {
	if ( argc != 3 ) {
		fprintf( stderr, "usage: harness_interactions <scenario.scn> <golden.txt>\n" );
		return 2;
	}
	FILE *in = fopen( argv[1], "rt" );
	if ( in == NULL ) {
		fprintf( stderr, "cannot read %s\n", argv[1] );
		return 2;
	}
	// text mode: CRLF line ends, as the other data files of the repository
	out = fopen( argv[2], "wt" );
	if ( out == NULL ) {
		fprintf( stderr, "cannot write %s\n", argv[2] );
		return 2;
	}
	memset( &backEnd, 0, sizeof( backEnd ) );
	backEnd.overBright = 1;
	static char line[1048576];
	while ( fgets( line, sizeof( line ), in ) != NULL ) {
		size_t length = strlen( line );
		while ( length > 0 && ( line[length - 1] == '\n' || line[length - 1] == '\r' || line[length - 1] == ' ' ) ) {
			line[--length] = 0;
		}
		char *start = line;
		while ( *start == ' ' || *start == '\t' ) start++;
		if ( *start == 0 || *start == '#' ) {
			continue;
		}
		// only the commands that call the backend are written
		if ( !strncmp( start, "draw", 4 ) || !strncmp( start, "default", 7 ) || !strncmp( start, "dump", 4 ) ) {
			Line( "> %s", start );
		}
		try {
			Run( start );
		} catch ( harnessError_t & ) {
			// common->Error and common->FatalError: the command stops here, the next one goes on
		}
	}
	fclose( in );
	fclose( out );
	return 0;
}
