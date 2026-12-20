{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 backend - the ARB programs (types)                       }
{                                                                              }
{  Port of program_t of renderer\tr_local.h and progDef_t of                   }
{  renderer\draw_arb2.cpp (id Software, Doom 3, GPL v3).                       }
{  Copyright (C) 1999-2011 id Software LLC, a ZeniMax Media company.           }
{                                                                              }
{  This unit is derived from the Doom 3 GPL source code and is therefore       }
{  available under the GNU General Public License, version 3 or (at your       }
{  option) any later version, with the additional terms of the Doom 3 Source   }
{  Code License (Reference\doom3\COPYING.txt: preservation of legal notices    }
{  and trademarks, no use of the licensors' names for publicity, warranty      }
{  disclaimer). The repository as a whole is GPL v2 or later.                  }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Backend.Programs.Types;

{$I DelphiDoom.D3Backend.inc}

interface

const
  /// <summary>glext.h: GL_VERTEX_PROGRAM_ARB</summary>
  D3_GL_VERTEX_PROGRAM = $8620;
  /// <summary>glext.h: GL_FRAGMENT_PROGRAM_ARB</summary>
  D3_GL_FRAGMENT_PROGRAM = $8804;
  /// <summary>glext.h: GL_PROGRAM_FORMAT_ASCII_ARB</summary>
  D3_GL_PROGRAM_FORMAT_ASCII = $8875;
  /// <summary>glext.h: GL_PROGRAM_ERROR_POSITION_ARB</summary>
  D3_GL_PROGRAM_ERROR_POSITION = $864B;
  /// <summary>glext.h: GL_PROGRAM_ERROR_STRING_ARB</summary>
  D3_GL_PROGRAM_ERROR_STRING = $8874;
  /// <summary>GL_INVALID_OPERATION: the error of a program that does not compile</summary>
  D3_GL_INVALID_OPERATION = $0502;

  // program_t of tr_local.h, in its order (D3_VPROG_STENCIL_SHADOW is in DelphiDoom.D3Backend.Shadow.Types)
  /// <summary>PROG_INVALID</summary>
  D3_PROG_INVALID = 0;
  /// <summary>VPROG_INTERACTION</summary>
  D3_VPROG_INTERACTION = 1;
  /// <summary>VPROG_ENVIRONMENT</summary>
  D3_VPROG_ENVIRONMENT = 2;
  /// <summary>VPROG_BUMPY_ENVIRONMENT</summary>
  D3_VPROG_BUMPY_ENVIRONMENT = 3;
  /// <summary>VPROG_R200_INTERACTION</summary>
  D3_VPROG_R200_INTERACTION = 4;
  /// <summary>VPROG_NV20_BUMP_AND_LIGHT (5 is VPROG_STENCIL_SHADOW)</summary>
  D3_VPROG_NV20_BUMP_AND_LIGHT = 6;
  /// <summary>VPROG_NV20_DIFFUSE_COLOR</summary>
  D3_VPROG_NV20_DIFFUSE_COLOR = 7;
  /// <summary>VPROG_NV20_SPECULAR_COLOR</summary>
  D3_VPROG_NV20_SPECULAR_COLOR = 8;
  /// <summary>VPROG_NV20_DIFFUSE_AND_SPECULAR_COLOR</summary>
  D3_VPROG_NV20_DIFFUSE_AND_SPECULAR_COLOR = 9;
  /// <summary>VPROG_TEST</summary>
  D3_VPROG_TEST = 10;
  /// <summary>FPROG_INTERACTION</summary>
  D3_FPROG_INTERACTION = 11;
  /// <summary>FPROG_ENVIRONMENT</summary>
  D3_FPROG_ENVIRONMENT = 12;
  /// <summary>FPROG_BUMPY_ENVIRONMENT</summary>
  D3_FPROG_BUMPY_ENVIRONMENT = 13;
  /// <summary>FPROG_TEST</summary>
  D3_FPROG_TEST = 14;
  /// <summary>VPROG_AMBIENT</summary>
  D3_VPROG_AMBIENT = 15;
  /// <summary>FPROG_AMBIENT</summary>
  D3_FPROG_AMBIENT = 16;
  /// <summary>VPROG_GLASSWARP</summary>
  D3_VPROG_GLASSWARP = 17;
  /// <summary>FPROG_GLASSWARP</summary>
  D3_FPROG_GLASSWARP = 18;
  /// <summary>PROG_USER: the first name of a program that a material names (PROG_USER + its index)</summary>
  D3_PROG_USER = 19;

  /// <summary>MAX_GLPROGS of draw_arb2.cpp: the size of the table of the programs</summary>
  D3_MAX_GLPROGS = 200;
  /// <summary>The size of progDef_t.name: a name keeps at most 63 characters (strncpy)</summary>
  D3_PROGRAM_NAME_SIZE = 64;

type
  /// <summary>progDef_t: a program of the table, its target, its GL name (0 until loaded) and its file name</summary>
  TD3ProgramEntry = record
    /// <summary>GL_VERTEX_PROGRAM_ARB or GL_FRAGMENT_PROGRAM_ARB</summary>
    Target: Cardinal;
    /// <summary>
    ///   The GL name (program_t for the built in programs, PROG_USER + index for the others; 0 not loaded)
    /// </summary>
    Ident: Cardinal;
    /// <summary>The file in glprogs/ ('test.vfp'); empty for a free slot</summary>
    Name: AnsiString;
  end;

  /// <summary>The members of glconfig_t that the loading of the programs reads</summary>
  TD3ProgramConfig = record
    /// <summary>glConfig.isInitialized: without a context the file is read and nothing else is done</summary>
    IsInitialized: Boolean;
    /// <summary>glConfig.ARBVertexProgramAvailable</summary>
    VertexProgramAvailable: Boolean;
    /// <summary>glConfig.ARBFragmentProgramAvailable</summary>
    FragmentProgramAvailable: Boolean;
    /// <summary>A context with both extensions (every card of the ARB2 path)</summary>
    class function Make: TD3ProgramConfig; static;
  end;

implementation

{ TD3ProgramConfig }

class function TD3ProgramConfig.Make: TD3ProgramConfig;
begin
  Result.IsInitialized := True;
  Result.VertexProgramAvailable := True;
  Result.FragmentProgramAvailable := True;
end;

end.
