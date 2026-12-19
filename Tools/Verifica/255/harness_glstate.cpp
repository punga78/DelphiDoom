// Issue #255 (Doom 3, phase 8, ARB2 backend, slice 1): driver of the parity harness of the GL state machine of the backend.
// Written for this repository (GPL v2 or later). Build-Harness-GlState.ps1 cuts the REAL code out of Reference\doom3\neo at
// build time and puts it where the @@...@@ markers are (nothing of Doom 3 is stored in the repository):
//   Image.h        textureType_t
//   Material.h     cullType_t
//   tr_local.h     tmu_t, MAX_MULTITEXTURE_UNITS, glstate_t, the GLS_* bits
//   tr_backend.cpp RB_SetDefaultGLState, GL_SelectTexture, GL_Cull, GL_TexEnv, GL_ClearStateDelta, GL_State, RB_SetGL2D
// No idlib: the qgl* functions are stubs that write the line that TGlCallEncoder writes for the same call (the name, an
// integer in decimal, a GLenum as $ and at least four upper case hexadecimal digits, a float as # and its 32 bits, a double as #
// and its 64 bits); glConfig, backEnd, the two cvars and common are fakes with the members the real code reads.
//
// Usage: harness_glstate.exe <scenario.scn> <golden.txt>
//
// SCENARIO ('#' lines and empty lines are skipped; numbers in decimal or 0x hexadecimal):
//   config key=value ...   glConfig: units (maxTextureUnits), imageunits (maxTextureImageUnits), texture3d, cubemap, width, height
//   caching 0|1            r_useStateCaching
//   scissor 0|1            r_useScissor
//   mirror 0|1             backEnd.viewDef->isMirror
//   default                RB_SetDefaultGLState
//   state <bits>           GL_State
//   cull <type>            GL_Cull (0 front, 1 back, 2 two sided)
//   tmu <unit>             GL_SelectTexture
//   texenv <env>           GL_TexEnv
//   cleardelta             GL_ClearStateDelta
//   invalidatecull         backEnd.glState.faceCulling = -1, as RB_BeginDrawingView (slice 2)
//   gl2d                   RB_SetGL2D
//   dump                   the state vector: STATE tmu=<currenttmu> cull=<faceCulling> bits=<glStateBits %08X> force=<0|1>
//                          env=<texEnv of the 8 units>
// GOLDEN: for every command "> " and the command as written, then the GL calls it made, one per line, then WARNING <text> for
// common->Warning and ERROR <text> for common->Error (the Error throws: the rest of the call is not run, as in the engine).

#include <windows.h>
#include <gl/gl.h>
#include "glext.h"
#include <stdio.h>
#include <stdlib.h>
#include <stdarg.h>
#include <string.h>
#include <assert.h>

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

// the qgl* stubs, with the argument kinds of the thunks of DelphiDoom.OpenGl.Recorder.Thunks
static void qglClearDepth( GLclampd depth ) { Line( "glClearDepth(#%016llX)", DoubleBits( depth ) ); }
static void qglColor4f( GLfloat r, GLfloat g, GLfloat b, GLfloat a ) {
	Line( "glColor4f(#%08X,#%08X,#%08X,#%08X)", FloatBits( r ), FloatBits( g ), FloatBits( b ), FloatBits( a ) );
}
static void qglEnableClientState( GLenum array ) { Line( "glEnableClientState($%04X)", array ); }
static void qglDisableClientState( GLenum array ) { Line( "glDisableClientState($%04X)", array ); }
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
static void qglClientActiveTextureARB( GLenum texture ) { Line( "glClientActiveTextureARB($%04X)", texture ); }
static void qglTexGenf( GLenum coord, GLenum pname, GLfloat param ) {
	Line( "glTexGenf($%04X,$%04X,#%08X)", coord, pname, FloatBits( param ) );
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

// the engine around the cut code
struct harnessError_t { int dummy; };

struct fakeCommon_t {
	void Warning( const char *fmt, ... ) {
		char text[1024];
		va_list args;
		va_start( args, fmt );
		vsnprintf( text, sizeof( text ), fmt, args );
		va_end( args );
		Line( "WARNING %s", text );
	}
	void Error( const char *fmt, ... ) {
		char text[1024];
		va_list args;
		va_start( args, fmt );
		vsnprintf( text, sizeof( text ), fmt, args );
		va_end( args );
		size_t length = strlen( text );
		while ( length > 0 && ( text[length - 1] == '\n' || text[length - 1] == '\r' ) ) {
			text[--length] = 0;
		}
		Line( "ERROR %s", text );
		harnessError_t error = { 0 };
		throw error;
	}
};
static fakeCommon_t commonObject;
static fakeCommon_t *common = &commonObject;

struct fakeCVar_t {
	bool value;
	bool GetBool( void ) const { return value; }
};
static fakeCVar_t r_useStateCaching = { true };
static fakeCVar_t r_useScissor = { true };

struct fakeGlConfig_t {
	int vidWidth, vidHeight;
	int maxTextureUnits, maxTextureImageUnits;
	bool texture3DAvailable, cubeMapAvailable;
};
static fakeGlConfig_t glConfig = { 640, 480, 4, 16, true, true };

static void RB_LogComment( const char *comment, ... ) {
	// tr.logFile is NULL unless r_logFile is set: the original writes nothing
}

@@IMAGE_TYPES@@

@@MATERIAL_TYPES@@

@@TRLOCAL_TYPES@@

struct fakeViewDef_t { bool isMirror; };
static fakeViewDef_t viewDefObject = { false };

struct fakeBackEnd_t {
	glstate_t glState;
	fakeViewDef_t *viewDef;
};
static fakeBackEnd_t backEnd = { {}, &viewDefObject };

void GL_SelectTexture( int unit );
void GL_TexEnv( int env );
void GL_Cull( int cullType );
void GL_State( int stateBits );

@@TRBACKEND@@

static const char *Value( const char *text, const char *key ) {
	size_t keyLength = strlen( key );
	const char *p = text;
	while ( ( p = strstr( p, key ) ) != NULL ) {
		if ( ( p == text || p[-1] == ' ' ) && p[keyLength] == '=' ) {
			return p + keyLength + 1;
		}
		p += keyLength;
	}
	return NULL;
}

static void Configure( const char *arguments ) {
	const char *v;
	if ( ( v = Value( arguments, "units" ) ) != NULL ) glConfig.maxTextureUnits = (int)strtol( v, NULL, 0 );
	if ( ( v = Value( arguments, "imageunits" ) ) != NULL ) glConfig.maxTextureImageUnits = (int)strtol( v, NULL, 0 );
	if ( ( v = Value( arguments, "texture3d" ) ) != NULL ) glConfig.texture3DAvailable = strtol( v, NULL, 0 ) != 0;
	if ( ( v = Value( arguments, "cubemap" ) ) != NULL ) glConfig.cubeMapAvailable = strtol( v, NULL, 0 ) != 0;
	if ( ( v = Value( arguments, "width" ) ) != NULL ) glConfig.vidWidth = (int)strtol( v, NULL, 0 );
	if ( ( v = Value( arguments, "height" ) ) != NULL ) glConfig.vidHeight = (int)strtol( v, NULL, 0 );
}

static int Number( const char *text ) {
	// strtoul: 0x70000000 and the other high bits do not overflow
	return (int)strtoul( text, NULL, 0 );
}

static void Run( char *line ) {
	char *arguments = strchr( line, ' ' );
	if ( arguments != NULL ) {
		*arguments++ = 0;
		while ( *arguments == ' ' ) arguments++;
	} else {
		arguments = line + strlen( line );
	}
	if ( !strcmp( line, "config" ) ) {
		Configure( arguments );
	} else if ( !strcmp( line, "caching" ) ) {
		r_useStateCaching.value = Number( arguments ) != 0;
	} else if ( !strcmp( line, "scissor" ) ) {
		r_useScissor.value = Number( arguments ) != 0;
	} else if ( !strcmp( line, "mirror" ) ) {
		viewDefObject.isMirror = Number( arguments ) != 0;
	} else if ( !strcmp( line, "default" ) ) {
		RB_SetDefaultGLState();
	} else if ( !strcmp( line, "state" ) ) {
		GL_State( Number( arguments ) );
	} else if ( !strcmp( line, "cull" ) ) {
		GL_Cull( Number( arguments ) );
	} else if ( !strcmp( line, "tmu" ) ) {
		GL_SelectTexture( Number( arguments ) );
	} else if ( !strcmp( line, "texenv" ) ) {
		GL_TexEnv( Number( arguments ) );
	} else if ( !strcmp( line, "cleardelta" ) ) {
		GL_ClearStateDelta();
	} else if ( !strcmp( line, "invalidatecull" ) ) {
		// RB_BeginDrawingView (slice 2): force face culling to set next time
		backEnd.glState.faceCulling = -1;
	} else if ( !strcmp( line, "gl2d" ) ) {
		RB_SetGL2D();
	} else if ( !strcmp( line, "dump" ) ) {
		const glstate_t &s = backEnd.glState;
		Line( "STATE tmu=%d cull=%d bits=%08X force=%d env=%d,%d,%d,%d,%d,%d,%d,%d", s.currenttmu, s.faceCulling,
			(unsigned)s.glStateBits, s.forceGlState ? 1 : 0, s.tmu[0].texEnv, s.tmu[1].texEnv, s.tmu[2].texEnv, s.tmu[3].texEnv,
			s.tmu[4].texEnv, s.tmu[5].texEnv, s.tmu[6].texEnv, s.tmu[7].texEnv );
	} else {
		fprintf( stderr, "unknown command: %s\n", line );
		exit( 3 );
	}
}

int main( int argc, char **argv ) {
	if ( argc != 3 ) {
		fprintf( stderr, "usage: harness_glstate <scenario.scn> <golden.txt>\n" );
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
	char line[1024];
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
		Line( "> %s", start );
		try {
			Run( start );
		} catch ( harnessError_t & ) {
			// common->Error: the call stops here, the next command goes on
		}
	}
	fclose( in );
	fclose( out );
	return 0;
}
