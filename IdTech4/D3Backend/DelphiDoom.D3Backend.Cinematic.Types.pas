{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 backend - the frame of a cinematic                       }
{                                                                              }
{  cinData_t of Cinematic.h, as RB_BindVariableStageImage reads it (slice 8 of }
{  docs\DOOM3_BACKEND_ARB2.md). Written for the repository.                    }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Backend.Cinematic.Types;

{$I DelphiDoom.D3Backend.inc}

interface

uses
  System.SysUtils;

type
  /// <summary>
  ///   cinData_t: the frame of a cinematic, Width x Height RGBA pixels (six faces of a cube one under the other when
  ///   Height is Width * 6); Pixels nil when the cinematic has no image (cin.image NULL: the stage binds _black)
  /// </summary>
  TD3BackendCinematicFrame = record
    Width: Integer;
    Height: Integer;
    Pixels: TBytes;
  end;

implementation

end.
