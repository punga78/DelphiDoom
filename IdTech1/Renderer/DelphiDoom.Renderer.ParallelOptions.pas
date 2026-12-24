{******************************************************************************}
{                                                                              }
{  DelphiDoom: renderer library - option of the parallel work of the software  }
{  renderer                                                                    }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Renderer.ParallelOptions;

{$I DelphiDoom.Renderer.inc}

interface

type
  /// <summary>
  ///   The command line option that turns on the parallel work of the software renderer (issue #269):
  ///   -renderparallel N, with N worker threads for the wall columns and the flat spans of the frame.
  ///   Without the option the renderer draws everything in the main thread, as it always did
  /// </summary>
  TRendererParallelOptions = class sealed
  public
    const
      /// <summary>The name of the option on the command line</summary>
      ParameterName = '-renderparallel';
      /// <summary>The fewest worker threads: with one the work would only move to another thread</summary>
      MinThreadCount = 2;
      /// <summary>The most worker threads: the flats of the renderer have 16 slots (MAXFLATRENDERINGTHREADS8/32)</summary>
      MaxThreadCount = 16;
    /// <summary>
    ///   Reads the number of threads that follows the option. False when AText is not a whole decimal number or
    ///   is below MinThreadCount (AThreadCount is then 0, the option is off); a number above MaxThreadCount
    ///   gives MaxThreadCount
    /// </summary>
    class function TryParseThreadCount(const AText: string; out AThreadCount: Integer): Boolean; static;
  end;

implementation

uses
  System.SysUtils;

{ TRendererParallelOptions }

//==============================================================================
//
// TRendererParallelOptions.TryParseThreadCount
//
//==============================================================================
class function TRendererParallelOptions.TryParseThreadCount(const AText: string; out AThreadCount: Integer): Boolean;
var
  LIndex: Integer;
  LValue: Int64;
  LText: string;
begin
  AThreadCount := 0;
  LText := Trim(AText);
  if (LText = '') or (Length(LText) > 9) then
    Exit(False);
  // only the digits: TryStrToInt would also take '$10' and '-3'
  for LIndex := 1 to Length(LText) do
    if not CharInSet(LText[LIndex], ['0'..'9']) then
      Exit(False);
  LValue := StrToInt64(LText);
  if LValue < MinThreadCount then
    Exit(False);
  if LValue > MaxThreadCount then
    LValue := MaxThreadCount;
  AThreadCount := Integer(LValue);
  Result := True;
end;

end.
