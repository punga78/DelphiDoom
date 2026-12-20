// Issue #255 (Doom 3, phase 8, ARB2 backend, slice 8): driver of the parity harness of the subviews, the copies of the frame
// buffer and the cinematics: RC_COPY_RENDER (RB_CopyRender), the copy of _currentRender and RB_BindVariableStageImage with the
// REAL idImage::CopyFramebuffer, idImage::UploadScratch, idImage::GetDownsize and MakePowerOfTwo of Image_load.cpp, inside the
// whole RB_STD_DrawView of harness_shaderpasses.cpp (slice 6), which this file copies (not shared: the grammar of its
// scenarios is a superset of that one). Written for this repository (GPL v2 or later).
// Build-Harness-Subviews.ps1 cuts the REAL code out of Reference\doom3\neo at build time and puts it where the @@...@@ markers
// are (nothing of Doom 3 is stored in the repository):
//   Image.h            textureType_t
//   Material.h         dynamicidImage_t, colorStage_t .. shaderStage_t, materialCoverage_t, materialSort_t, cullType_t,
//                      materialFlags_t
//   tr_local.h         class idScreenRect, renderCommand_t .. copyRenderCommand_t, tmu_t, glstate_t, backEndCounters_t,
//                      the GLS_* bits, backEndName_t, program_t
//   tr_main.cpp        idScreenRect::Equals, R_GlobalPlaneToLocal, R_GlobalPointToLocal, myGlMultMatrix, R_TransposeGLMatrix
//   tr_light.cpp       R_SkyboxTexGen (the driver calls it for a material whose Texgen() is TG_SKYBOX_CUBE, as R_AddDrawSurf)
//   tr_backend.cpp     RB_SetDefaultGLState, GL_SelectTexture, GL_Cull, GL_TexEnv, GL_ClearStateDelta, GL_State, RB_SetGL2D,
//                      RB_SetBuffer, RB_SwapBuffers, RB_CopyRender, RB_ExecuteBackEndCommands
//   tr_render.cpp      RB_DrawElementsWithCounters, the three depth hacks, RB_RenderDrawSurfListWithFunction,
//                      RB_GetShaderTextureMatrix, RB_LoadShaderTextureMatrix, RB_DetermineLightScale, RB_BeginDrawingView,
//                      RB_DrawView, RB_RenderTriangleSurface, RB_T_RenderTriangleSurface, RB_RenderDrawSurfChainWithFunction,
//                      RB_BindVariableStageImage
//   draw_common.cpp    RB_PrepareStageTexturing, RB_FinishStageTexturing, RB_T_FillDepthBuffer, RB_STD_FillDepthBuffer,
//                      RB_SetProgramEnvironment, RB_SetProgramEnvironmentSpace, RB_STD_T_RenderShaderPasses,
//                      RB_STD_DrawShaderPasses, RB_T_BlendLight, RB_BlendLight, RB_T_BasicFog, RB_FogPass, RB_STD_FogAllLights,
//                      RB_STD_LightScale, RB_STD_DrawView (fogPlanes, static in the file, is declared by the driver)
//   tr_rendertools.cpp RB_RenderDebugTools (its tools are stubs that do nothing: every r_show* cvar is off by default)
//   Image_load.cpp     MakePowerOfTwo, idImage::GetDownsize, idImage::Bind, idImage::CopyFramebuffer, idImage::UploadScratch
//   Image_init.cpp     idImageManager::BindNull
// No idlib: the types are fakes with the members the real code reads (idDrawVert has the 60 bytes of the real one). The qgl*
// functions are stubs that write the line of TGlCallEncoder. Only the light loop (RB_ARB2_DrawInteractions, slices 3 and 5) is a
// stub that writes a PASS line. The image a subview leaves in its stage (the end of R_RemoteRender, R_MirrorRender and
// R_XrayRender of tr_subview.cpp: they need the whole frontend) is written again in Capture below, from the three functions; the
// cinematic of a stage is a fake idCinematic (CINEMATIC <ms>, pixels from the seed). R_WobbleskyTexGen is not cut.
//
// Usage: harness_subviews.exe <scenario.scn> <golden.txt>
//
// SCENARIO: see Tests\Data\D3Backend\subviews\README.txt (the commands of the shader pass scenarios and the ones of slice 8).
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
#include <malloc.h>
#define _alloca16( x ) _alloca( x )
#define Mem_Alloc( size ) malloc( size )
#define Mem_Free( p ) free( p )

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
static void qglColorPointer( GLint size, GLenum type, GLsizei stride, const void *pointer ) {
	SetPointer( &colorArray, size, type, stride, pointer );
	Line( "glColorPointer(%d,$%04X,%d,%s)", size, type, stride, pointer ? "ptr" : "nil" );
}
static void qglProgramEnvParameter4fvARB( GLenum target, GLuint index, const GLfloat *params ) {
	Line( "glProgramEnvParameter4fvARB($%04X,%u,%s)", target, index, Block( params, 16 ).c_str() );
}
static void qglProgramLocalParameter4fvARB( GLenum target, GLuint index, const GLfloat *params ) {
	Line( "glProgramLocalParameter4fvARB($%04X,%u,%s)", target, index, Block( params, 16 ).c_str() );
}
static void qglTexEnvfv( GLenum target, GLenum pname, const GLfloat *params ) {
	Line( "glTexEnvfv($%04X,$%04X,%s)", target, pname, Block( params, pname == GL_TEXTURE_ENV_COLOR ? 16 : 4 ).c_str() );
}
static void qglColor3fv( const GLfloat *v ) { Line( "glColor3fv(%s)", Block( v, 12 ).c_str() ); }
static void qglPushMatrix( void ) { Line( "glPushMatrix()" ); }
static void qglPopMatrix( void ) { Line( "glPopMatrix()" ); }
static void qglBegin( GLenum mode ) { Line( "glBegin($%04X)", mode ); }
static void qglEnd( void ) { Line( "glEnd()" ); }
static void qglVertex2f( GLfloat x, GLfloat y ) { Line( "glVertex2f(#%08X,#%08X)", FloatBits( x ), FloatBits( y ) ); }
static void qglPrioritizeTextures( GLsizei n, const GLuint *textures, const GLclampf *priorities ) {
	Line( "glPrioritizeTextures(%d)", n );
}
// slice 8: the copies of the frame buffer and the uploads of the cinematics (the pixels are GL_RGBA / GL_UNSIGNED_BYTE)
static void qglReadBuffer( GLenum mode ) { Line( "glReadBuffer($%04X)", mode ); }
static void qglCopyTexImage2D( GLenum target, GLint level, GLenum internalFormat, GLint x, GLint y, GLsizei width,
	GLsizei height, GLint border ) {
	Line( "glCopyTexImage2D($%04X,%d,$%04X,%d,%d,%d,%d,%d)", target, level, internalFormat, x, y, width, height, border );
}
static void qglCopyTexSubImage2D( GLenum target, GLint level, GLint xoffset, GLint yoffset, GLint x, GLint y, GLsizei width,
	GLsizei height ) {
	Line( "glCopyTexSubImage2D($%04X,%d,%d,%d,%d,%d,%d,%d)", target, level, xoffset, yoffset, x, y, width, height );
}
static void qglTexImage2D( GLenum target, GLint level, GLint internalformat, GLsizei width, GLsizei height, GLint border,
	GLenum format, GLenum type, const GLvoid *pixels ) {
	Line( "glTexImage2D($%04X,%d,%d,%d,%d,%d,$%04X,$%04X,%s)", target, level, internalformat, width, height, border, format,
		type, Block( pixels, (long long)width * height * 4 ).c_str() );
}
static void qglTexSubImage2D( GLenum target, GLint level, GLint xoffset, GLint yoffset, GLsizei width, GLsizei height,
	GLenum format, GLenum type, const GLvoid *pixels ) {
	Line( "glTexSubImage2D($%04X,%d,%d,%d,%d,%d,$%04X,$%04X,%s)", target, level, xoffset, yoffset, width, height, format, type,
		Block( pixels, (long long)width * height * 4 ).c_str() );
}
static void qglTexParameterf( GLenum target, GLenum pname, GLfloat param ) {
	Line( "glTexParameterf($%04X,$%04X,#%08X)", target, pname, FloatBits( param ) );
}
static void qglTexParameteri( GLenum target, GLenum pname, GLint param ) {
	Line( "glTexParameteri($%04X,$%04X,%d)", target, pname, param );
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
	void Printf( const char *fmt, ... ) {
		char text[1024];
		va_list args;
		va_start( args, fmt );
		vsnprintf( text, sizeof( text ), fmt, args );
		va_end( args );
		Trimmed( text );
		Line( "PRINTF %s", text );
	}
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
static fakeCVar_t r_offsetFactor = { "r_offsetfactor", "0" };
static fakeCVar_t r_offsetUnits = { "r_offsetunits", "-600" };
static fakeCVar_t r_lightScale = { "r_lightScale", "2" };
static fakeCVar_t r_skipRender = { "r_skipRender", "0" };
static fakeCVar_t r_skipRenderContext = { "r_skipRenderContext", "0" };
static fakeCVar_t r_clear = { "r_clear", "2" };
static fakeCVar_t r_lockSurfaces = { "r_lockSurfaces", "0" };
static fakeCVar_t r_singleArea = { "r_singleArea", "0" };
static fakeCVar_t r_showOverDraw = { "r_showOverDraw", "0" };
static fakeCVar_t r_showImages = { "r_showImages", "0" };
static fakeCVar_t r_finish = { "r_finish", "0" };
static fakeCVar_t r_frontBuffer = { "r_frontBuffer", "0" };
static fakeCVar_t r_skipCopyTexture = { "r_skipCopyTexture", "0" };
static fakeCVar_t r_debugRenderToTexture = { "r_debugRenderToTexture", "0" };
static fakeCVar_t r_testGamma = { "r_testGamma", "0" };
static fakeCVar_t r_testGammaBias = { "r_testGammaBias", "0" };
static fakeCVar_t com_purgeAll = { "com_purgeAll", "0" };
static fakeCVar_t r_skipAmbient = { "r_skipAmbient", "0" };
static fakeCVar_t r_skipPostProcess = { "r_skipPostProcess", "0" };
static fakeCVar_t r_skipNewAmbient = { "r_skipNewAmbient", "0" };
static fakeCVar_t r_skipFogLights = { "r_skipFogLights", "0" };
static fakeCVar_t r_skipBlendLights = { "r_skipBlendLights", "0" };
static fakeCVar_t r_skipLightScale = { "r_skipLightScale", "0" };
static fakeCVar_t r_skipDynamicTextures = { "r_skipDynamicTextures", "0" };
static fakeCVar_t *cvars[] = { &r_useStateCaching, &r_useScissor, &r_singleTriangle, &r_offsetFactor, &r_offsetUnits,
	&r_lightScale, &r_skipRender, &r_clear, &r_finish, &r_frontBuffer, &r_skipAmbient, &r_skipPostProcess, &r_skipNewAmbient,
	&r_skipFogLights, &r_skipBlendLights, &r_skipLightScale, &r_skipCopyTexture, &r_skipDynamicTextures, NULL };

// cvarSystem->GetCVarBool( "g_lowresFullscreenFX" ) of CopyFramebuffer (a cvar of the game)
struct fakeCVarSystem_t {
	bool lowresFullscreenFX;
	bool GetCVarBool( const char *name ) const {
		if ( strcmp( name, "g_lowresFullscreenFX" ) ) {
			fprintf( stderr, "unknown cvar: %s\n", name );
			exit( 3 );
		}
		return lowresFullscreenFX;
	}
};
static fakeCVarSystem_t cvarSystemObject = { false };
static fakeCVarSystem_t *cvarSystem = &cvarSystemObject;

struct fakeGlConfig_t {
	int vidWidth, vidHeight;
	int maxTextureUnits, maxTextureImageUnits;
	bool texture3DAvailable, cubeMapAvailable;
	int stencilBits;
	bool ARBVertexProgramAvailable;
	int maxTextureSize;
};
static fakeGlConfig_t glConfig = { 640, 480, 4, 16, true, true, 8, true, 2048 };

static void RB_LogComment( const char *comment, ... ) {
	// tr.logFile is NULL unless r_logFile is set: the original writes nothing
}

static int Sys_Milliseconds( void ) { return 0; }
static void GLimp_SwapBuffers( void ) { Line( "GLimp_SwapBuffers()" ); }
static void GLimp_DeactivateContext( void ) { Line( "GLimp_DeactivateContext()" ); }
static void GLimp_ActivateContext( void ) { Line( "GLimp_ActivateContext()" ); }

@@IMAGE_TYPES@@

class idImage;
struct srfTriangles_t;
struct idVec3;

typedef struct {
	int imageWidth, imageHeight;
	const byte *image;
	int status;
} cinData_t;

// the cinematic of a stage (slice 8): ImageForTime writes CINEMATIC <ms> and gives width x height pixels made from the seed plus
// the time (s = s * 1103515245 + 12345, byte (s >> 16) & 255, four bytes a pixel), or no image when the width is 0; no scenario
// has a mega texture (newStage->megaTexture stays NULL)
class idCinematic {
public:
	int width, height;
	unsigned seed;
	std::vector<byte> pixels;
	cinData_t ImageForTime( int milliseconds ) {
		cinData_t cin;
		memset( &cin, 0, sizeof( cin ) );
		Line( "CINEMATIC %d", milliseconds );
		if ( width <= 0 ) {
			return cin;
		}
		pixels.resize( (size_t)width * height * 4 );
		unsigned s = seed + (unsigned)milliseconds;
		for ( size_t i = 0; i < pixels.size(); i++ ) {
			s = s * 1103515245u + 12345u;
			pixels[i] = (byte)( ( s >> 16 ) & 255 );
		}
		cin.imageWidth = width;
		cin.imageHeight = height;
		cin.image = &pixels[0];
		return cin;
	}
};

class idMegaTexture {
public:
	void SetMappingForSurface( const srfTriangles_t *tri ) { Line( "MEGATEXTURE" ); }
	void BindForViewOrigin( const idVec3 &origin ) { Line( "MEGATEXTURE" ); }
	void Unbind( void ) { Line( "MEGATEXTURE" ); }
};

@@MATERIAL_TYPES@@

struct idVec2 {
	float x, y;
	float *ToFloatPtr( void ) { return &x; }
	const float *ToFloatPtr( void ) const { return &x; }
};

struct idVec3 {
	float x, y, z;
	float operator[]( int index ) const { return ( &x )[index]; }
	float &operator[]( int index ) { return ( &x )[index]; }
	// idVec3::operator*( const idVec3 & ): the dot product
	float operator*( const idVec3 &a ) const { return x * a.x + y * a.y + z * a.z; }
	float *ToFloatPtr( void ) { return &x; }
	const float *ToFloatPtr( void ) const { return &x; }
};

struct idVec4 {
	float x, y, z, w;
	float *ToFloatPtr( void ) { return &x; }
	const float *ToFloatPtr( void ) const { return &x; }
};

class idPlane {
public:
	float a, b, c, d;
	float operator[]( int index ) const { return ( &a )[index]; }
	float &operator[]( int index ) { return ( &a )[index]; }
	const idVec3 &Normal( void ) const { return *reinterpret_cast<const idVec3 *>( &a ); }
	float *ToFloatPtr( void ) { return &a; }
	const float *ToFloatPtr( void ) const { return &a; }
};

#define DotProduct( a, b)			((a)[0]*(b)[0]+(a)[1]*(b)[1]+(a)[2]*(b)[2])
#define VectorSubtract( a, b, c )	((c)[0]=(a)[0]-(b)[0],(c)[1]=(a)[1]-(b)[1],(c)[2]=(a)[2]-(b)[2])

typedef struct {
	idVec4 xyz;
} shadowCache_t;

class idDrawVert {
public:
	idVec3 xyz;
	idVec2 st;
	idVec3 normal;
	idVec3 tangents[2];
	byte color[4];
};
typedef char drawVertSize_t[sizeof( idDrawVert ) == 60 ? 1 : -1];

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
	int uploadWidth, uploadHeight;
	// the members that GetDownsize reads (the images of R_RGBA8Image: TD_HIGH_QUALITY, no down size)
	textureDepth_t depth;
	bool allowDownSize;
	void Bind();
	void UploadScratch( const byte *pic, int width, int height );
	void CopyFramebuffer( int x, int y, int imageWidth, int imageHeight, bool useOversizedBuffer );
	void GetDownsize( int &scaled_width, int &scaled_height ) const;
	void StartBackgroundImageLoad( void ) {}
	void ActuallyLoadImage( bool checkForPrecompressed, bool fromBackEnd ) {
		common->Error( "idImage::ActuallyLoadImage: %s is not loaded", imgName.c_str() );
	}
};

class idImageManager {
public:
	idImage cacheLRU;
	idImage *whiteImage;
	idImage *alphaNotchImage;
	idImage *scratchImage;
	idImage *scratchImage2;
	idImage *currentRenderImage;
	idImage *fogImage;
	idImage *fogEnterImage;
	idImage *defaultImage;
	idImage *blackImage;
	idImage *cinematicImage;
	// the cvars of GetDownsize, at the defaults of the original
	fakeCVar_t image_downSize, image_downSizeLimit, image_downSizeSpecular, image_downSizeSpecularLimit;
	fakeCVar_t image_downSizeBump, image_downSizeBumpLimit, image_forceDownSize;
	void BindNull();
	void CompleteBackgroundImageLoads( void ) {}
};
static idImageManager imageManagerObject;
static idImageManager *globalImages = &imageManagerObject;

struct vertCache_t {
	void *pointer;
};

class idVertexCache {
public:
	void *Position( vertCache_t *buffer ) { return buffer->pointer; }
	void UnbindIndex( void ) { Line( "UNBINDINDEX" ); }
	// the frame is the whole run: nothing is freed
	vertCache_t *AllocFrameTemp( void *data, int size ) {
		vertCache_t *block = new vertCache_t;
		block->pointer = malloc( size > 0 ? size : 1 );
		memcpy( block->pointer, data, size );
		return block;
	}
};
static idVertexCache vertexCache;

struct srfTriangles_t {
	int numVerts;
	idDrawVert *verts;
	int numIndexes;
	glIndex_t *indexes;
	vertCache_t *ambientCache;
	vertCache_t *indexCache;
	vertCache_t *shadowCache;
	srfTriangles_t *ambientSurface;
};

class idMaterial {
public:
	char name[128];
	bool drawn;
	materialCoverage_t coverage;
	float sort;
	int materialFlags;
	float polygonOffset;
	int numStages;
	shaderStage_t *stages;
	bool IsDrawn( void ) const { return drawn; }
	materialCoverage_t Coverage( void ) const { return coverage; }
	float GetSort( void ) const { return sort; }
	bool TestMaterialFlag( const int flag ) const { return ( materialFlags & flag ) != 0; }
	float GetPolygonOffset( void ) const { return polygonOffset; }
	int GetNumStages( void ) const { return numStages; }
	const shaderStage_t *GetStage( const int index ) const { return &stages[index]; }
	// the members of slice 6, set by the command shader of the scenario
	bool hasAmbient;
	bool portalSky;
	bool suppressInSubview;
	cullType_t cullType;
	int bumpStage;
	bool fogLight;
	bool blendLight;
	int texGenRegisters[4];
	const shaderStage_t *GetBumpStage( void ) const { return bumpStage >= 0 ? &stages[bumpStage] : NULL; }
	bool SuppressInSubview( void ) const { return suppressInSubview; }
	bool HasAmbient( void ) const { return hasAmbient; }
	bool IsPortalSky( void ) const { return portalSky; }
	cullType_t GetCullType( void ) const { return cullType; }
	bool IsFogLight( void ) const { return fogLight; }
	bool IsBlendLight( void ) const { return blendLight; }
	const int *GetTexGenRegisters( void ) const { return texGenRegisters; }
	// idMaterial::Texgen
	texgen_t Texgen( void ) const {
		for ( int i = 0; i < numStages; i++ ) {
			if ( stages[i].texture.texgen != TG_EXPLICIT ) {
				return stages[i].texture.texgen;
			}
		}
		return TG_EXPLICIT;
	}
};

struct fakeEntityParms_t {
	int xrayIndex;
};

struct fakeEntityDef_t {
	fakeEntityParms_t parms;
};

// the tag of the original: RB_SetProgramEnvironmentSpace names it
struct viewEntity_s {
	struct viewEntity_s *next;
	fakeEntityDef_t *entityDef;
	bool weaponDepthHack;
	float modelDepthHack;
	float modelMatrix[16];
	float modelViewMatrix[16];
};
typedef viewEntity_s viewEntity_t;

// idMath::Fabs clears the sign bit
struct idMath {
	static float Fabs( float f ) {
		int tmp;
		memcpy( &tmp, &f, sizeof( tmp ) );
		tmp &= 0x7FFFFFFF;
		memcpy( &f, &tmp, sizeof( f ) );
		return f;
	}
};

struct viewDef_t;

class idStr {
public:
	static int Length( const char *s ) { return (int)strlen( s ); }
};

@@TRLOCAL_TYPES@@

struct drawSurf_t {
	const srfTriangles_t *geo;
	const viewEntity_t *space;
	const idMaterial *material;
	float sort;
	const float *shaderRegisters;
	const drawSurf_t *nextOnLight;
	idScreenRect scissorRect;
	int dsFlags;
	vertCache_t *dynamicTexCoords;
};

struct viewLight_t {
	viewLight_t *next;
	const idMaterial *lightShader;
	const float *shaderRegisters;
	const drawSurf_t *localInteractions;
	const drawSurf_t *globalInteractions;
	const drawSurf_t *translucentInteractions;
	idImage *falloffImage;
	const srfTriangles_t *frustumTris;
	idPlane fogPlane;
	idPlane lightProject[4];
};

struct fakeRenderView_t {
	idVec3 vieworg;
	float shaderParms[12];
};

struct viewDef_t {
	viewEntity_t *viewEntitys;
	viewLight_t *viewLights;
	drawSurf_t **drawSurfs;
	int numDrawSurfs;
	int numClipPlanes;
	idPlane clipPlanes[1];
	idScreenRect viewport;
	idScreenRect scissor;
	float projectionMatrix[16];
	bool isMirror;
	bool isXraySubview;
	viewEntity_t worldSpace;
	float floatTime;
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
	bool currentRenderCopied;
	glstate_t glState;
	int c_copyFrameBuffer;
	float lightColor[4];
};
static backEndState_t backEnd;

struct fakeRenderSystem_t {
	void *logFile;
	int viewportOffset[2];
	backEndName_t backEndRenderer;
	float backEndRendererMaxLight;
	idImage *testImage;
};
static fakeRenderSystem_t tr = { NULL, { 0, 0 }, BE_ARB2, 999, NULL };

void GL_SelectTexture( int unit );
void GL_TexEnv( int env );
void GL_Cull( int cullType );
void GL_State( int stateBits );
void RB_SetDefaultGLState( void );
void RB_DrawView( const void *data );
void RB_STD_DrawView( void );
void RB_BeginDrawingView( void );
void RB_DetermineLightScale( void );
void RB_RenderDrawSurfListWithFunction( drawSurf_t **drawSurfs, int numDrawSurfs, void (*triFunc_)( const drawSurf_t *) );
void RB_LoadShaderTextureMatrix( const float *shaderRegisters, const textureStage_t *texture );
void RB_DrawElementsWithCounters( const srfTriangles_t *tri );
void RB_RenderDebugTools( drawSurf_t **drawSurfs, int numDrawSurfs );
void R_GlobalPlaneToLocal( const float modelMatrix[16], const idPlane &in, idPlane &out );
void R_GlobalPointToLocal( const float modelMatrix[16], const idVec3 &in, idVec3 &out );
void RB_RenderDrawSurfChainWithFunction( const drawSurf_t *drawSurfs, void (*triFunc_)( const drawSurf_t *) );
void RB_RenderTriangleSurface( const srfTriangles_t *tri );
void RB_T_RenderTriangleSurface( const drawSurf_t *surf );
void RB_BindVariableStageImage( const textureStage_t *texture, const float *shaderRegisters );
void RB_STD_LightScale( void );
int RB_STD_DrawShaderPasses( drawSurf_t **drawSurfs, int numDrawSurfs );
void RB_STD_FogAllLights( void );
static void RB_DrawElementsImmediate( const srfTriangles_t *tri ) {
	common->Error( "RB_DrawElementsImmediate is not cut (no scenario draws a surface without vertex cache)" );
}
void myGlMultMatrix( const float a[16], const float b[16], float out[16] );
void R_TransposeGLMatrix( const float in[16], float out[16] );

// the passes of the later slices
static void RB_ARB_DrawInteractions( void ) { Line( "PASS RB_ARB_DrawInteractions" ); }
static void RB_NV10_DrawInteractions( void ) { Line( "PASS RB_NV10_DrawInteractions" ); }
static void RB_NV20_DrawInteractions( void ) { Line( "PASS RB_NV20_DrawInteractions" ); }
static void RB_R200_DrawInteractions( void ) { Line( "PASS RB_R200_DrawInteractions" ); }
static void RB_ARB2_DrawInteractions( void ) { Line( "PASS RB_ARB2_DrawInteractions" ); }

static void RB_ShowOverdraw( void ) {
	// r_showOverDraw 0
}
static void RB_ShowImages( void ) {
	// r_showImages 0
}

// the tools of RB_RenderDebugTools: all off
static void RB_ShowLightCount( void ) {}
static void RB_ShowShadowCount( void ) {}
static void RB_ShowTexturePolarity( drawSurf_t **drawSurfs, int numDrawSurfs ) {}
static void RB_ShowTangentSpace( drawSurf_t **drawSurfs, int numDrawSurfs ) {}
static void RB_ShowVertexColor( drawSurf_t **drawSurfs, int numDrawSurfs ) {}
static void RB_ShowTris( drawSurf_t **drawSurfs, int numDrawSurfs ) {}
static void RB_ShowUnsmoothedTangents( drawSurf_t **drawSurfs, int numDrawSurfs ) {}
static void RB_ShowSurfaceInfo( drawSurf_t **drawSurfs, int numDrawSurfs ) {}
static void RB_ShowEdges( drawSurf_t **drawSurfs, int numDrawSurfs ) {}
static void RB_ShowNormals( drawSurf_t **drawSurfs, int numDrawSurfs ) {}
static void RB_ShowViewEntitys( viewEntity_t *vModels ) {}
static void RB_ShowLights( void ) {}
static void RB_ShowTextureVectors( drawSurf_t **drawSurfs, int numDrawSurfs ) {}
static void RB_ShowDominantTris( drawSurf_t **drawSurfs, int numDrawSurfs ) {}
static void RB_TestGamma( void ) {}
static void RB_TestGammaBias( void ) {}
static void RB_TestImage( void ) {}
static void RB_ShowPortals( void ) {}
static void RB_ShowSilhouette( void ) {}
static void RB_ShowDepthBuffer( void ) {}
static void RB_ShowIntensity( void ) {}
static void RB_ShowDebugLines( void ) {}
static void RB_ShowDebugText( void ) {}
static void RB_ShowDebugPolygons( void ) {}
static void RB_ShowTrace( drawSurf_t **drawSurfs, int numDrawSurfs ) {}

int backEndStartTime, backEndFinishTime;

@@TRMAIN@@

@@TRLIGHT@@

static idPlane fogPlanes[4];

@@IMAGES@@

@@TRBACKEND@@

@@TRRENDER@@

@@DRAWCOMMON@@

@@RENDERTOOLS@@

// ---------------------------------------------------------------------------------------------------------------------------
// the scenario

struct scnMaterial_t {
	idMaterial material;
	std::vector<shaderStage_t> stages;
};

struct scnSurface_t {
	int space;
	int material;
	idScreenRect scissor;
	bool cache;
	std::vector<float> registers;
	std::vector<glIndex_t> indexes;
	std::vector<idDrawVert> verts;
};

struct scnLitSurface_t {
	bool global;
	int space;
	int material;
	idScreenRect scissor;
	int ambient;
	std::vector<float> registers;
	std::vector<glIndex_t> indexes;
};

struct scnLight_t {
	int material;
	int local, global, translucent;
	std::vector<float> registers;
	idImage *falloff;
	idPlane fogPlane;
	idPlane lightProject[4];
	bool frustum;
	std::vector<idDrawVert> frustumVerts;
	std::vector<glIndex_t> frustumIndexes;
	std::vector<scnLitSurface_t> litSurfaces;
};

struct scnView_t {
	bool entities;
	bool mirror;
	idScreenRect viewport, scissor;
	float projection[16];
	int numClipPlanes;
	idPlane clipPlane;
	std::vector<viewEntity_t> spaces;
	std::vector<scnSurface_t> surfaces;
	std::vector<scnLight_t> lights;
	idVec3 vieworg;
	bool xray;
	viewEntity_t worldSpace;
	// slice 8: the clock of the cinematics
	float floatTime;
	float cinematicOffset;
};

// everything stays allocated until the end: the commands point into it
struct builtView_t {
	viewDef_t def;
	std::vector<viewEntity_t> spaces;
	std::vector<srfTriangles_t> tris;
	std::vector<vertCache_t> caches;
	std::vector<drawSurf_t> surfs;
	std::vector<drawSurf_t *> surfPointers;
	std::vector<viewLight_t> lights;
	drawSurf_t dummy;
	scnView_t source;
	// the light surfaces and the frustums of the lights (kept with a fixed size: their pointers are in the chains)
	std::vector<srfTriangles_t> litTris;
	std::vector<drawSurf_t> litSurfs;
	std::vector<srfTriangles_t> frustumTris;
	std::vector<vertCache_t> frustumCaches;
};

static std::vector<idImage *> images;
static std::vector<scnMaterial_t *> materials;
static scnView_t view;
static std::vector<builtView_t *> builtViews;
static std::vector<emptyCommand_t *> commands;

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

static int Int( char **cursor ) { return (int)strtoul( Need( cursor ), NULL, 0 ); }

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

static int FindMaterial( const char *name ) {
	for ( size_t i = 0; i < materials.size(); i++ ) {
		if ( !strcmp( materials[i]->material.name, name ) ) return (int)i;
	}
	fprintf( stderr, "unknown material %s\n", name );
	exit( 3 );
}

static idImage *FindImage( const char *name ) {
	for ( size_t i = 0; i < images.size(); i++ ) {
		if ( !strcmp( images[i]->imgName.text, name ) ) return images[i];
	}
	fprintf( stderr, "unknown image %s\n", name );
	exit( 3 );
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

static void ResetView( void ) {
	view = scnView_t();
	view.entities = true;
	view.mirror = false;
	memset( &view.viewport, 0, sizeof( view.viewport ) );
	memset( &view.scissor, 0, sizeof( view.scissor ) );
	memset( view.projection, 0, sizeof( view.projection ) );
	view.numClipPlanes = 0;
	memset( &view.clipPlane, 0, sizeof( view.clipPlane ) );
	memset( &view.vieworg, 0, sizeof( view.vieworg ) );
	view.xray = false;
	memset( &view.worldSpace, 0, sizeof( view.worldSpace ) );
	view.floatTime = 0;
	view.cinematicOffset = 0;
}

static GLuint lastTexture = 0;

// the end of R_RemoteRender, R_MirrorRender and R_XrayRender (tr_subview.cpp), then CaptureRenderToImage with the crop at 0, 0:
// the image the stage takes, and the copy command into it
static void Capture( shaderStage_t &stage, int width, int height ) {
	textureStage_t *ts = &stage.texture;
	switch ( ts->dynamic ) {
	case DI_REMOTE_RENDER:
		if ( !ts->image ) {
			ts->image = globalImages->scratchImage;
		}
		break;
	case DI_MIRROR_RENDER:
		ts->image = globalImages->scratchImage;
		break;
	case DI_XRAY_RENDER:
		ts->image = globalImages->scratchImage2;
		break;
	default:
		common->Error( "the stage makes no subview" );
	}
	copyRenderCommand_t *cmd = new copyRenderCommand_t;
	memset( cmd, 0, sizeof( *cmd ) );
	cmd->commandId = RC_COPY_RENDER;
	cmd->x = 0;
	cmd->y = 0;
	cmd->imageWidth = width;
	cmd->imageHeight = height;
	cmd->image = ts->image;
	commands.push_back( (emptyCommand_t *)cmd );
}

static void BuildView( void ) {
	builtView_t *built = new builtView_t;
	built->source = view;
	const scnView_t &v = built->source;
	memset( &built->def, 0, sizeof( built->def ) );
	built->spaces = v.spaces;
	for ( size_t i = 0; i + 1 < built->spaces.size(); i++ ) built->spaces[i].next = &built->spaces[i + 1];
	size_t count = v.surfaces.size();
	built->tris.resize( count );
	built->caches.resize( count );
	built->surfs.resize( count );
	built->surfPointers.resize( count );
	for ( size_t i = 0; i < count; i++ ) {
		const scnSurface_t &s = v.surfaces[i];
		srfTriangles_t &tri = built->tris[i];
		memset( &tri, 0, sizeof( tri ) );
		tri.numVerts = (int)s.verts.size();
		tri.verts = s.verts.empty() ? NULL : const_cast<idDrawVert *>( &s.verts[0] );
		tri.numIndexes = (int)s.indexes.size();
		tri.indexes = s.indexes.empty() ? NULL : const_cast<glIndex_t *>( &s.indexes[0] );
		built->caches[i].pointer = tri.verts;
		tri.ambientCache = s.cache ? &built->caches[i] : NULL;
		drawSurf_t &surf = built->surfs[i];
		memset( &surf, 0, sizeof( surf ) );
		surf.geo = &tri;
		surf.space = &built->spaces[s.space];
		surf.material = &materials[s.material]->material;
		surf.sort = surf.material->GetSort();
		surf.shaderRegisters = s.registers.empty() ? NULL : &s.registers[0];
		surf.scissorRect = s.scissor;
		built->surfPointers[i] = &surf;
		// R_AddDrawSurf: the skybox surfaces need a dynamic texgen
		if ( surf.material->Texgen() == TG_SKYBOX_CUBE ) {
			R_SkyboxTexGen( &surf, v.vieworg );
		} else if ( surf.material->Texgen() == TG_WOBBLESKY_CUBE ) {
			fprintf( stderr, "R_WobbleskyTexGen is not cut\n" );
			exit( 3 );
		}
	}
	// the light surfaces of every light, then the frustums
	size_t litCount = 0;
	for ( size_t i = 0; i < v.lights.size(); i++ ) litCount += v.lights[i].litSurfaces.size();
	built->litTris.resize( litCount );
	built->litSurfs.resize( litCount );
	built->frustumTris.resize( v.lights.size() );
	built->frustumCaches.resize( v.lights.size() );
	memset( &built->dummy, 0, sizeof( built->dummy ) );
	built->lights.resize( v.lights.size() );
	size_t litIndex = 0;
	for ( size_t i = 0; i < v.lights.size(); i++ ) {
		viewLight_t &light = built->lights[i];
		memset( &light, 0, sizeof( light ) );
		light.next = i + 1 < v.lights.size() ? &built->lights[i + 1] : NULL;
		light.lightShader = &materials[v.lights[i].material]->material;
		light.shaderRegisters = v.lights[i].registers.empty() ? NULL : &v.lights[i].registers[0];
		light.localInteractions = v.lights[i].local ? &built->dummy : NULL;
		light.globalInteractions = v.lights[i].global ? &built->dummy : NULL;
		light.translucentInteractions = v.lights[i].translucent ? &built->dummy : NULL;
		light.falloffImage = v.lights[i].falloff;
		light.fogPlane = v.lights[i].fogPlane;
		for ( int j = 0; j < 4; j++ ) light.lightProject[j] = v.lights[i].lightProject[j];
		if ( v.lights[i].frustum ) {
			srfTriangles_t &tri = built->frustumTris[i];
			memset( &tri, 0, sizeof( tri ) );
			tri.numVerts = (int)v.lights[i].frustumVerts.size();
			tri.verts = tri.numVerts ? const_cast<idDrawVert *>( &v.lights[i].frustumVerts[0] ) : NULL;
			tri.numIndexes = (int)v.lights[i].frustumIndexes.size();
			tri.indexes = tri.numIndexes ? const_cast<glIndex_t *>( &v.lights[i].frustumIndexes[0] ) : NULL;
			built->frustumCaches[i].pointer = tri.verts;
			tri.ambientCache = tri.verts ? &built->frustumCaches[i] : NULL;
			light.frustumTris = &tri;
		}
		// the chains: global and local in their order (nextOnLight)
		drawSurf_t *lastGlobal = NULL, *lastLocal = NULL;
		if ( !v.lights[i].litSurfaces.empty() ) {
			light.localInteractions = NULL;
			light.globalInteractions = NULL;
		}
		for ( size_t j = 0; j < v.lights[i].litSurfaces.size(); j++ ) {
			const scnLitSurface_t &ls = v.lights[i].litSurfaces[j];
			srfTriangles_t &tri = built->litTris[litIndex];
			drawSurf_t &surf = built->litSurfs[litIndex];
			litIndex++;
			memset( &tri, 0, sizeof( tri ) );
			if ( ls.ambient >= 0 ) {
				const srfTriangles_t &ambient = built->tris[ls.ambient];
				tri.numVerts = ambient.numVerts;
				tri.verts = ambient.verts;
				tri.ambientCache = ambient.ambientCache;
			}
			tri.numIndexes = (int)ls.indexes.size();
			tri.indexes = tri.numIndexes ? const_cast<glIndex_t *>( &ls.indexes[0] ) : NULL;
			memset( &surf, 0, sizeof( surf ) );
			surf.geo = &tri;
			surf.space = &built->spaces[ls.space];
			surf.material = &materials[ls.material]->material;
			surf.sort = surf.material->GetSort();
			surf.shaderRegisters = ls.registers.empty() ? NULL : &ls.registers[0];
			surf.scissorRect = ls.scissor;
			if ( ls.global ) {
				if ( lastGlobal ) lastGlobal->nextOnLight = &surf; else light.globalInteractions = &surf;
				lastGlobal = &surf;
			} else {
				if ( lastLocal ) lastLocal->nextOnLight = &surf; else light.localInteractions = &surf;
				lastLocal = &surf;
			}
		}
	}
	viewDef_t &def = built->def;
	def.viewEntitys = v.entities ? ( built->spaces.empty() ? &def.worldSpace : &built->spaces[0] ) : NULL;
	def.viewLights = built->lights.empty() ? NULL : &built->lights[0];
	def.drawSurfs = count ? &built->surfPointers[0] : NULL;
	def.numDrawSurfs = (int)count;
	def.numClipPlanes = v.numClipPlanes;
	def.clipPlanes[0] = v.clipPlane;
	def.viewport = v.viewport;
	def.scissor = v.scissor;
	memcpy( def.projectionMatrix, v.projection, sizeof( def.projectionMatrix ) );
	def.isMirror = v.mirror;
	def.isXraySubview = v.xray;
	def.worldSpace = v.worldSpace;
	def.renderView.vieworg = v.vieworg;
	def.floatTime = v.floatTime;
	def.renderView.shaderParms[11] = v.cinematicOffset;
	builtViews.push_back( built );

	drawSurfsCommand_t *cmd = new drawSurfsCommand_t;
	memset( cmd, 0, sizeof( *cmd ) );
	cmd->commandId = RC_DRAW_VIEW;
	cmd->viewDef = &built->def;
	commands.push_back( (emptyCommand_t *)cmd );
}

static void Execute( void ) {
	if ( commands.empty() ) {
		emptyCommand_t *nop = new emptyCommand_t;
		memset( nop, 0, sizeof( *nop ) );
		nop->commandId = RC_NOP;
		commands.push_back( nop );
	}
	for ( size_t i = 0; i + 1 < commands.size(); i++ ) {
		commands[i]->next = (renderCommand_t *)commands[i + 1];
	}
	commands.back()->next = NULL;
	RB_ExecuteBackEndCommands( commands[0] );
	commands.clear();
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
			else if ( !strcmp( token, "width" ) ) glConfig.vidWidth = number;
			else if ( !strcmp( token, "height" ) ) glConfig.vidHeight = number;
			else if ( !strcmp( token, "stencil" ) ) glConfig.stencilBits = number;
			else if ( !strcmp( token, "maxsize" ) ) glConfig.maxTextureSize = number;
			else exit( 3 );
		}
	} else if ( !strcmp( command, "cvar" ) ) {
		char *name = Need( &cursor );
		while ( *cursor == ' ' ) cursor++;
		if ( !strcmp( name, "g_lowresFullscreenFX" ) ) {
			cvarSystemObject.lowresFullscreenFX = atoi( cursor ) != 0;
			return;
		}
		for ( int i = 0; cvars[i]; i++ ) {
			if ( !strcmp( cvars[i]->name, name ) ) {
				strncpy( cvars[i]->value, cursor, sizeof( cvars[i]->value ) - 1 );
				return;
			}
		}
		fprintf( stderr, "unknown cvar %s\n", name );
		exit( 3 );
	} else if ( !strcmp( command, "offset" ) ) {
		tr.viewportOffset[0] = Int( &cursor );
		tr.viewportOffset[1] = Int( &cursor );
	} else if ( !strcmp( command, "image" ) ) {
		idImage *image = new idImage;
		memset( image, 0, sizeof( *image ) );
		strncpy( image->imgName.text, Need( &cursor ), sizeof( image->imgName.text ) - 1 );
		image->type = (textureType_t)Int( &cursor );
		image->texnum = (GLuint)Int( &cursor );
		images.push_back( image );
		if ( !strcmp( image->imgName.text, "_white" ) ) globalImages->whiteImage = image;
		if ( !strcmp( image->imgName.text, "_alphaNotch" ) ) globalImages->alphaNotchImage = image;
		if ( !strcmp( image->imgName.text, "_scratch" ) ) globalImages->scratchImage = image;
		if ( !strcmp( image->imgName.text, "_scratch2" ) ) globalImages->scratchImage2 = image;
		if ( !strcmp( image->imgName.text, "_currentRender" ) ) globalImages->currentRenderImage = image;
		if ( !strcmp( image->imgName.text, "_fog" ) ) globalImages->fogImage = image;
		if ( !strcmp( image->imgName.text, "_fogEnter" ) ) globalImages->fogEnterImage = image;
		if ( !strcmp( image->imgName.text, "_default" ) ) globalImages->defaultImage = image;
		if ( !strcmp( image->imgName.text, "_black" ) ) globalImages->blackImage = image;
		if ( !strcmp( image->imgName.text, "_cinematic" ) ) globalImages->cinematicImage = image;
	} else if ( !strcmp( command, "glimage" ) ) {
		// an image whose texture the backend writes: loaded with the next texture name, 2D, of the given upload size, as
		// R_RGBA8Image leaves it (TD_HIGH_QUALITY, no down size)
		idImage *image = new idImage;
		memset( image, 0, sizeof( *image ) );
		strncpy( image->imgName.text, Need( &cursor ), sizeof( image->imgName.text ) - 1 );
		image->type = TT_2D;
		image->texnum = ++lastTexture;
		image->uploadWidth = Int( &cursor );
		image->uploadHeight = Int( &cursor );
		image->depth = TD_HIGH_QUALITY;
		image->allowDownSize = false;
		images.push_back( image );
		if ( !strcmp( image->imgName.text, "_scratch" ) ) globalImages->scratchImage = image;
		if ( !strcmp( image->imgName.text, "_scratch2" ) ) globalImages->scratchImage2 = image;
		if ( !strcmp( image->imgName.text, "_currentRender" ) ) globalImages->currentRenderImage = image;
		if ( !strcmp( image->imgName.text, "_cinematic" ) ) globalImages->cinematicImage = image;
	} else if ( !strcmp( command, "cinematic" ) ) {
		shaderStage_t &stage = materials.back()->stages.back();
		idCinematic *cinematic = new idCinematic;
		cinematic->width = Int( &cursor );
		cinematic->height = Int( &cursor );
		cinematic->seed = (unsigned)strtoul( Need( &cursor ), NULL, 0 );
		stage.texture.cinematic = cinematic;
	} else if ( !strcmp( command, "time" ) ) {
		view.floatTime = Float( &cursor );
		view.cinematicOffset = Float( &cursor );
	} else if ( !strcmp( command, "capture" ) ) {
		scnMaterial_t *m = materials[FindMaterial( Need( &cursor ) )];
		int stage = Int( &cursor );
		int width = Int( &cursor );
		int height = Int( &cursor );
		Capture( m->stages[stage], width, height );
	} else if ( !strcmp( command, "copyrender" ) ) {
		char *name = Need( &cursor );
		copyRenderCommand_t *cmd = new copyRenderCommand_t;
		memset( cmd, 0, sizeof( *cmd ) );
		cmd->commandId = RC_COPY_RENDER;
		cmd->image = strcmp( name, "-" ) ? FindImage( name ) : NULL;
		cmd->x = Int( &cursor );
		cmd->y = Int( &cursor );
		cmd->imageWidth = Int( &cursor );
		cmd->imageHeight = Int( &cursor );
		commands.push_back( (emptyCommand_t *)cmd );
	} else if ( !strcmp( command, "upload" ) ) {
		idImage *image = FindImage( Need( &cursor ) );
		image->uploadWidth = Int( &cursor );
		image->uploadHeight = Int( &cursor );
	} else if ( !strcmp( command, "material" ) ) {
		scnMaterial_t *m = new scnMaterial_t;
		memset( &m->material, 0, sizeof( m->material ) );
		strncpy( m->material.name, Need( &cursor ), sizeof( m->material.name ) - 1 );
		m->material.drawn = Int( &cursor ) != 0;
		m->material.coverage = (materialCoverage_t)Int( &cursor );
		m->material.sort = Float( &cursor );
		m->material.materialFlags = Int( &cursor );
		m->material.polygonOffset = Float( &cursor );
		m->material.hasAmbient = true;
		m->material.cullType = CT_FRONT_SIDED;
		m->material.bumpStage = -1;
		materials.push_back( m );
	} else if ( !strcmp( command, "shader" ) ) {
		idMaterial &m = materials.back()->material;
		m.hasAmbient = Int( &cursor ) != 0;
		m.portalSky = Int( &cursor ) != 0;
		m.suppressInSubview = Int( &cursor ) != 0;
		m.cullType = (cullType_t)Int( &cursor );
		m.bumpStage = Int( &cursor );
	} else if ( !strcmp( command, "texgenregs" ) ) {
		idMaterial &m = materials.back()->material;
		for ( int i = 0; i < 3; i++ ) m.texGenRegisters[i] = Int( &cursor );
	} else if ( !strcmp( command, "stagex" ) ) {
		shaderStage_t &stage = materials.back()->stages.back();
		stage.lighting = (stageLighting_t)Int( &cursor );
		stage.drawStateBits = Int( &cursor );
		stage.vertexColor = (stageVertexColor_t)Int( &cursor );
		stage.texture.dynamic = (dynamicidImage_t)Int( &cursor );
	} else if ( !strcmp( command, "newstage" ) ) {
		shaderStage_t &stage = materials.back()->stages.back();
		newShaderStage_t *ns = new newShaderStage_t;
		memset( ns, 0, sizeof( *ns ) );
		ns->vertexProgram = Int( &cursor );
		ns->fragmentProgram = Int( &cursor );
		ns->numVertexParms = Int( &cursor );
		for ( int i = 0; i < ns->numVertexParms; i++ ) for ( int j = 0; j < 4; j++ ) ns->vertexParms[i][j] = Int( &cursor );
		ns->numFragmentProgramImages = Int( &cursor );
		for ( int i = 0; i < ns->numFragmentProgramImages; i++ ) {
			char *image = Need( &cursor );
			ns->fragmentProgramImages[i] = strcmp( image, "-" ) ? FindImage( image ) : NULL;
		}
		stage.newStage = ns;
	} else if ( !strcmp( command, "stage" ) ) {
		scnMaterial_t *m = materials.back();
		shaderStage_t stage;
		memset( &stage, 0, sizeof( stage ) );
		stage.conditionRegister = Int( &cursor );
		stage.hasAlphaTest = Int( &cursor ) != 0;
		stage.alphaTestRegister = Int( &cursor );
		for ( int i = 0; i < 4; i++ ) stage.color.registers[i] = Int( &cursor );
		char *image = Need( &cursor );
		stage.texture.image = strcmp( image, "-" ) ? FindImage( image ) : NULL;
		stage.texture.texgen = (texgen_t)Int( &cursor );
		stage.texture.hasMatrix = Int( &cursor ) != 0;
		for ( int i = 0; i < 2; i++ ) for ( int j = 0; j < 3; j++ ) stage.texture.matrix[i][j] = Int( &cursor );
		stage.privatePolygonOffset = Float( &cursor );
		m->stages.push_back( stage );
		m->material.numStages = (int)m->stages.size();
		m->material.stages = &m->stages[0];
	} else if ( !strcmp( command, "view" ) ) {
		ResetView();
		view.entities = Int( &cursor ) != 0;
		view.mirror = Int( &cursor ) != 0;
		view.viewport = Rect( &cursor );
		view.scissor = Rect( &cursor );
	} else if ( !strcmp( command, "projection" ) ) {
		Matrix( &cursor, view.projection );
	} else if ( !strcmp( command, "clip" ) ) {
		view.numClipPlanes = 1;
		for ( int i = 0; i < 4; i++ ) view.clipPlane[i] = Float( &cursor );
	} else if ( !strcmp( command, "space" ) ) {
		viewEntity_t space;
		memset( &space, 0, sizeof( space ) );
		space.weaponDepthHack = Int( &cursor ) != 0;
		space.modelDepthHack = Float( &cursor );
		Matrix( &cursor, space.modelMatrix );
		Matrix( &cursor, space.modelViewMatrix );
		view.spaces.push_back( space );
	} else if ( !strcmp( command, "light" ) ) {
		scnLight_t light;
		light.material = FindMaterial( Need( &cursor ) );
		light.local = Int( &cursor );
		light.global = Int( &cursor );
		light.translucent = Int( &cursor );
		// the fog and blend lights of slice 6: the shader of the light is one
		if ( Int( &cursor ) ) materials[light.material]->material.fogLight = true;
		if ( Int( &cursor ) ) materials[light.material]->material.blendLight = true;
		light.falloff = NULL;
		memset( &light.fogPlane, 0, sizeof( light.fogPlane ) );
		memset( light.lightProject, 0, sizeof( light.lightProject ) );
		light.frustum = false;
		char *token;
		while ( ( token = Next( &cursor ) ) != NULL ) {
			char *p = token;
			light.registers.push_back( Float( &p ) );
		}
		view.lights.push_back( light );
	} else if ( !strcmp( command, "surf" ) ) {
		scnSurface_t surface;
		surface.space = Int( &cursor );
		surface.material = FindMaterial( Need( &cursor ) );
		surface.scissor = Rect( &cursor );
		surface.cache = Int( &cursor ) != 0;
		view.surfaces.push_back( surface );
	} else if ( !strcmp( command, "regs" ) ) {
		char *token;
		while ( ( token = Next( &cursor ) ) != NULL ) {
			char *p = token;
			view.surfaces.back().registers.push_back( Float( &p ) );
		}
	} else if ( !strcmp( command, "idx" ) ) {
		char *token;
		while ( ( token = Next( &cursor ) ) != NULL ) {
			view.surfaces.back().indexes.push_back( (glIndex_t)strtol( token, NULL, 0 ) );
		}
	} else if ( !strcmp( command, "vert" ) ) {
		idDrawVert v;
		memset( &v, 0, sizeof( v ) );
		v.xyz.x = Float( &cursor );
		v.xyz.y = Float( &cursor );
		v.xyz.z = Float( &cursor );
		v.st.x = Float( &cursor );
		v.st.y = Float( &cursor );
		if ( *cursor ) {
			v.normal.x = Float( &cursor );
			v.normal.y = Float( &cursor );
			v.normal.z = Float( &cursor );
		}
		view.surfaces.back().verts.push_back( v );
	} else if ( !strcmp( command, "vertx" ) ) {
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
		view.surfaces.back().verts.push_back( v );
	} else if ( !strcmp( command, "eye" ) ) {
		view.vieworg.x = Float( &cursor );
		view.vieworg.y = Float( &cursor );
		view.vieworg.z = Float( &cursor );
	} else if ( !strcmp( command, "xray" ) ) {
		view.xray = true;
	} else if ( !strcmp( command, "world" ) ) {
		Matrix( &cursor, view.worldSpace.modelMatrix );
		Matrix( &cursor, view.worldSpace.modelViewMatrix );
	} else if ( !strcmp( command, "entity" ) ) {
		fakeEntityDef_t *def = new fakeEntityDef_t;
		def->parms.xrayIndex = Int( &cursor );
		view.spaces.back().entityDef = def;
	} else if ( !strcmp( command, "lightx" ) ) {
		scnLight_t &light = view.lights.back();
		char *image = Need( &cursor );
		light.falloff = strcmp( image, "-" ) ? FindImage( image ) : NULL;
		for ( int i = 0; i < 4; i++ ) light.fogPlane[i] = Float( &cursor );
		for ( int j = 0; j < 4; j++ ) for ( int i = 0; i < 4; i++ ) light.lightProject[j][i] = Float( &cursor );
	} else if ( !strcmp( command, "frustum" ) ) {
		view.lights.back().frustum = true;
	} else if ( !strcmp( command, "fvert" ) ) {
		idDrawVert v;
		memset( &v, 0, sizeof( v ) );
		v.xyz.x = Float( &cursor );
		v.xyz.y = Float( &cursor );
		v.xyz.z = Float( &cursor );
		view.lights.back().frustumVerts.push_back( v );
	} else if ( !strcmp( command, "fidx" ) ) {
		char *token;
		while ( ( token = Next( &cursor ) ) != NULL ) {
			view.lights.back().frustumIndexes.push_back( (glIndex_t)strtol( token, NULL, 0 ) );
		}
	} else if ( !strcmp( command, "litsurf" ) ) {
		scnLitSurface_t ls;
		ls.global = !strcmp( Need( &cursor ), "global" );
		ls.space = Int( &cursor );
		ls.material = FindMaterial( Need( &cursor ) );
		ls.scissor = Rect( &cursor );
		ls.ambient = Int( &cursor );
		view.lights.back().litSurfaces.push_back( ls );
	} else if ( !strcmp( command, "litregs" ) ) {
		char *token;
		while ( ( token = Next( &cursor ) ) != NULL ) {
			char *p = token;
			view.lights.back().litSurfaces.back().registers.push_back( Float( &p ) );
		}
	} else if ( !strcmp( command, "litidx" ) ) {
		char *token;
		while ( ( token = Next( &cursor ) ) != NULL ) {
			view.lights.back().litSurfaces.back().indexes.push_back( (glIndex_t)strtol( token, NULL, 0 ) );
		}
	} else if ( !strcmp( command, "drawview" ) ) {
		BuildView();
	} else if ( !strcmp( command, "setbuffer" ) ) {
		setBufferCommand_t *cmd = new setBufferCommand_t;
		memset( cmd, 0, sizeof( *cmd ) );
		cmd->commandId = RC_SET_BUFFER;
		cmd->buffer = (GLenum)Int( &cursor );
		cmd->frameCount = Int( &cursor );
		commands.push_back( (emptyCommand_t *)cmd );
	} else if ( !strcmp( command, "swap" ) ) {
		emptyCommand_t *cmd = new emptyCommand_t;
		memset( cmd, 0, sizeof( *cmd ) );
		cmd->commandId = RC_SWAP_BUFFERS;
		commands.push_back( cmd );
	} else if ( !strcmp( command, "nop" ) ) {
		emptyCommand_t *cmd = new emptyCommand_t;
		memset( cmd, 0, sizeof( *cmd ) );
		cmd->commandId = RC_NOP;
		commands.push_back( cmd );
	} else if ( !strcmp( command, "execute" ) ) {
		Execute();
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
		fprintf( stderr, "usage: harness_backend <scenario.scn> <golden.txt>\n" );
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
	ResetView();
	static char line[65536];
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
		// only the commands that call the backend are written: the data of the scene would make the golden huge
		if ( !strncmp( start, "execute", 7 ) || !strncmp( start, "default", 7 ) || !strncmp( start, "dump", 4 ) ) {
			Line( "> %s", start );
		}
		try {
			Run( start );
		} catch ( harnessError_t & ) {
			// common->Error: the call stops here, the next command goes on
			commands.clear();
		}
	}
	fclose( in );
	fclose( out );
	return 0;
}
