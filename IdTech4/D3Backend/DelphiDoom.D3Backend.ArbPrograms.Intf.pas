{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 backend - the ARB programs (contract)                    }
{                                                                              }
{  What the renderer asks of the table of the ARB programs: the GL name of a   }
{  program that a material or a pass names, the reload of all of them and the  }
{  choice of the ARB2 path. Written for the repository.                        }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Backend.ArbPrograms.Intf;

{$I DelphiDoom.D3Backend.inc}

interface

uses
  DelphiDoom.D3Backend.Programs.Types;

type
  /// <summary>The ARB programs of the backend (progs[] and the functions of draw_arb2.cpp that use it)</summary>
  ID3ArbPrograms = interface
    ['{B07C52E9-3F14-4D6A-9E28-41A6F0C3D875}']
    /// <summary>
    ///   R_FindARBProgram: the GL name of the program of the target whose name without extension is AProgram without
    ///   extension (case ignored); a new program is added to the table and loaded. 0 when it could not be loaded
    /// </summary>
    function FindProgram(const ATarget: Cardinal; const AProgram: AnsiString): Cardinal;
    /// <summary>R_LoadARBProgram: reads glprogs/name of the entry and gives it to GL</summary>
    procedure LoadProgram(const AIndex: Integer);
    /// <summary>R_ReloadARBPrograms_f: loads again every program of the table</summary>
    procedure ReloadPrograms;
    /// <summary>R_ARB2_Init: glConfig.allowARB2Path, true when both program extensions are there</summary>
    function InitArb2Path: Boolean;
    /// <summary>glConfig.allowARB2Path after InitArb2Path (false before)</summary>
    function AllowArb2Path: Boolean;
    /// <summary>The programs of the table (the slots before the first without a name)</summary>
    function Count: Integer;
    /// <summary>An entry of the table; EArgumentOutOfRangeException out of 0..Count - 1</summary>
    function Entry(const AIndex: Integer): TD3ProgramEntry;
  end;

implementation

end.
