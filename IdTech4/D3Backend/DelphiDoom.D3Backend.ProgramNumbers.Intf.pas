{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 backend - the numbers of the ARB programs (contract)     }
{                                                                              }
{  R_FindARBProgram (draw_arb2.cpp) as the shader passes ask it: the number    }
{  the vertex or fragment program of a stage is bound with. The programs are   }
{  loaded by slice 4 of docs\DOOM3_BACKEND_ARB2.md. Written for the            }
{  repository.                                                                 }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Backend.ProgramNumbers.Intf;

{$I DelphiDoom.D3Backend.inc}

interface

type
  /// <summary>
  ///   The program numbers of the stages with a vertex and fragment program (newShaderStage_t.vertexProgram and
  ///   fragmentProgram, that the original resolves when the material is parsed)
  /// </summary>
  ID3BackendProgramNumbers = interface
    ['{A3C51E80-9D27-4B64-B0F8-6E2D47C913A5}']
    /// <summary>
    ///   R_FindARBProgram: the number of the program AName (a vertex program if AFragment is false); the same name
    ///   gives the same number
    /// </summary>
    function ProgramNumber(const AName: AnsiString; const AFragment: Boolean): Cardinal;
  end;

implementation

end.
