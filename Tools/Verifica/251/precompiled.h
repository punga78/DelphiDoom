// Issue #251 (.proc models): stub of idlib/precompiled.h for the parity harness. Written for this repository. It
// declares the little that the REAL idlib (lexer, strings, vectors, bounds) needs from the engine and then includes
// the real idlib headers of the scratch copy. See Build-Harness-ProcModel.ps1.
#ifndef __PRECOMPILED_H__
#define __PRECOMPILED_H__
#include <stdio.h>
#include <stdlib.h>
#include <stdarg.h>
#include <string.h>
#include <assert.h>
#include <ctype.h>
#include <math.h>
#include <float.h>
#include <malloc.h>
#include <stdint.h>
#include <time.h>

#define ID_INLINE inline
#define id_attribute(x)
#define _alloca16(x) ((void *)((((uintptr_t)_alloca((x)+15)) + 15) & ~(uintptr_t)15))
#define ID_FORCE_INLINE inline
#define ID_TIME_T long
#define ALIGN16(x) x
#define ASSERT_ALIGN16(x)
#define ID_MSVC_INLINE
#define MAX_STRING_CHARS 1024
#define CPU_EASYARGS 1
typedef unsigned char byte; typedef unsigned short word; typedef unsigned int dword; typedef unsigned int uint; typedef unsigned long ulong;
class idVec3; class idVec4; class idFile;
#ifndef BIT
#define BIT(num) (1<<(num))
#endif
class idException { public: char error[4096]; idException(const char*t=""){strncpy(error,t,4095);error[4095]=0;} };
template<class T> ID_INLINE T Max(T x,T y){return (x>y)?x:y;}
template<class T> ID_INLINE T Min(T x,T y){return (x<y)?x:y;}

class idCommon;
class idSys {
public:
	const char* GetCallStackCurStr(int){return "";} void LockMemory(void*,int){} void UnlockMemory(void*,int){}
	double GetClockTicks(){return 0.0;} double ClockTicksPerSecond(){return 1000.0;}
};
class idFileSystem;
class idCVarSystem;
class idLib {
public:
	static idSys* sys; static idCommon* common; static idFileSystem* fileSystem; static idCVarSystem* cvarSystem;
	static void Error(const char*fmt,...); static void Warning(const char*fmt,...);
};
typedef int cpuid_t; enum { CPUID_NONE=0, CPUID_GENERIC=0 };
#define MAX_WORLD_COORD (128*1024)
#define PATHSEPERATOR_STR "\\"
#define STRTABLE_ID "#str_"
#define STRTABLE_ID_LENGTH 5
inline int LittleLong(int l) { return l; }
extern idSys* sys;

class idCommon {
public:
	virtual ~idCommon() {}
	virtual void Printf( const char *fmt, ... ) {}
	virtual void DPrintf( const char *fmt, ... ) {}
	virtual void Warning( const char *fmt, ... ) {}
	virtual void DWarning( const char *fmt, ... ) {}
	virtual void Error( const char *fmt, ... ) { throw idException( fmt ); }
	virtual void FatalError( const char *fmt, ... ) { throw idException( fmt ); }
};
extern idCommon* common;

class idFile {
public:
	int Length() { return 0; }
	long Timestamp() { return 0; }
	const char *GetFullPath() { return ""; }
	int Read( void *, int ) { return 0; }
	int Write( const void *, int ) { return 0; }
	int Printf( const char *, ... ) { return 0; }
};
class idFileSystem {
public:
	idFile *OpenFileRead( const char * ) { return 0; }
	idFile *OpenExplicitFileRead( const char * ) { return 0; }
	void CloseFile( idFile * ) {}
};
extern idFileSystem *fileSystem;

#include "Heap.h"
#include "containers/List.h"
#include "math/Simd.h"
#include "math/Math.h"
#include "math/Random.h"
#include "math/Complex.h"
#include "math/Vector.h"
#include "math/Matrix.h"
#include "math/Angles.h"
#include "math/Quat.h"
#include "math/Rotation.h"
#include "math/Plane.h"
#include "math/Pluecker.h"
#include "math/Polynomial.h"
#include "math/Extrapolate.h"
#include "math/Interpolate.h"
#include "math/Curve.h"
#include "math/Ode.h"
#include "math/Lcp.h"
#include "Str.h"
#include "bv/Sphere.h"
#include "bv/Bounds.h"
struct dominantTri_s { int v2, v3; float normalizationScale[3]; };
#include "geometry/DrawVert.h"
#include "geometry/JointTransform.h"
#include "hashing/CRC32.h"
#include "hashing/MD4.h"
#include "containers/HashIndex.h"
#include "containers/StrList.h"
#include "containers/StrPool.h"
#include "containers/StaticList.h"
#include "containers/LinkList.h"
#include "containers/Hierarchy.h"
#include "Token.h"
#include "Lexer.h"
#endif
