{******************************************************************************}
{                                                                              }
{  DelphiDoom: xcom surface library - the path data of SVG (the attribute d)   }
{  read into a path builder (issue 217)                                        }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.XcomSurface.SvgPathParser;

{$I DelphiDoom.XcomSurface.inc}

interface

uses
  System.SysUtils, DelphiDoom.XcomSurface.SvgTypes, DelphiDoom.XcomSurface.SvgPathBuilder;

type
  /// <summary>
  ///   The commands of the path data of SVG 1.1: M L H V C S Q T A Z, in capitals absolute and in small letters
  ///   relative to the current point, with the numbers repeated after a command (after M they are lines). The
  ///   control point of S and T is the reflection of the one before, or the current point. An error in the data ends
  ///   the path there, as the specification says (what was read is drawn)
  /// </summary>
  TXcomSvgPathParser = class
  public
    /// <summary>Gives the commands of AData to ABuilder; false when the data had an error (the path ends there)</summary>
    class function Parse(const AData: string; ABuilder: TXcomSvgPathBuilder): Boolean; static;
  end;

implementation

uses
  DelphiDoom.XcomSurface.SvgNumberReader;

class function TXcomSvgPathParser.Parse(const AData: string; ABuilder: TXcomSvgPathBuilder): Boolean;
var
  LReader: TXcomSvgNumberReader;
  LCommand: Char;
  LNext: Char;
  LRelative: Boolean;
  LOrigin: TXcomSvgPoint;
  LValues: array[0..6] of Int64;
  LCount: Integer;
  LIndex: Integer;
  LFlagLarge: Boolean;
  LFlagSweep: Boolean;
  LControl: TXcomSvgPoint;
  LControl2: TXcomSvgPoint;
  LPoint: TXcomSvgPoint;
  LLastCubic: TXcomSvgPoint;
  LLastQuad: TXcomSvgPoint;
  LPrevious: Char;
  LFirst: Boolean;
begin
  Result := True;
  LReader := TXcomSvgNumberReader.Create(AData);
  LCommand := #0;
  LPrevious := #0;
  LLastCubic := ABuilder.CurrentPoint;
  LLastQuad := ABuilder.CurrentPoint;
  LFirst := True;
  LFlagLarge := False;
  LFlagSweep := False;
  while not LReader.AtEnd do
  begin
    LNext := LReader.NextChar;
    if CharInSet(LNext, ['A'..'Z', 'a'..'z']) then
    begin
      LCommand := LNext;
      LReader.Skip;
      // the data must start with a move
      if LFirst and not CharInSet(LCommand, ['M', 'm']) then
        Exit(False);
      LFirst := False;
      if CharInSet(LCommand, ['Z', 'z']) then
      begin
        ABuilder.Close;
        LPrevious := 'Z';
        Continue;
      end;
    end
    else if (LCommand = #0) or CharInSet(LCommand, ['Z', 'z']) then
      // numbers without a command
      Exit(False);
    LRelative := CharInSet(LCommand, ['a'..'z']);
    if LRelative then
      LOrigin := ABuilder.CurrentPoint
    else
      LOrigin := TXcomSvgPoint.Make(0, 0);
    case UpCase(LCommand) of
      'M', 'L', 'T':
        LCount := 2;
      'H', 'V':
        LCount := 1;
      'C':
        LCount := 6;
      'S', 'Q':
        LCount := 4;
      'A':
        LCount := 7;
    else
      Exit(False);
    end;
    for LIndex := 0 to LCount - 1 do
      if UpCase(LCommand) = 'A' then
      begin
        if LIndex = 3 then
        begin
          if not LReader.TryReadFlag(LFlagLarge) then
            Exit(False);
        end
        else if LIndex = 4 then
        begin
          if not LReader.TryReadFlag(LFlagSweep) then
            Exit(False);
        end
        else if not LReader.TryReadNumber(LValues[LIndex]) then
          Exit(False);
      end
      else if not LReader.TryReadNumber(LValues[LIndex]) then
        Exit(False);
    case UpCase(LCommand) of
      'M':
        begin
          ABuilder.MoveTo(TXcomSvgPoint.Make(LOrigin.X + LValues[0], LOrigin.Y + LValues[1]));
          // the numbers that follow a move are lines
          if LCommand = 'M' then
            LCommand := 'L'
          else
            LCommand := 'l';
        end;
      'L':
        ABuilder.LineTo(TXcomSvgPoint.Make(LOrigin.X + LValues[0], LOrigin.Y + LValues[1]));
      'H':
        ABuilder.LineTo(TXcomSvgPoint.Make(LOrigin.X + LValues[0], ABuilder.CurrentPoint.Y));
      'V':
        ABuilder.LineTo(TXcomSvgPoint.Make(ABuilder.CurrentPoint.X, LOrigin.Y + LValues[0]));
      'C':
        begin
          LControl2 := TXcomSvgPoint.Make(LOrigin.X + LValues[2], LOrigin.Y + LValues[3]);
          ABuilder.CubicTo(TXcomSvgPoint.Make(LOrigin.X + LValues[0], LOrigin.Y + LValues[1]), LControl2,
            TXcomSvgPoint.Make(LOrigin.X + LValues[4], LOrigin.Y + LValues[5]));
          LLastCubic := LControl2;
        end;
      'S':
        begin
          // the first control point is the reflection of the second of a curve just before, else the current point
          if CharInSet(LPrevious, ['C', 'S']) then
            LControl := TXcomSvgPoint.Make(2 * ABuilder.CurrentPoint.X - LLastCubic.X,
              2 * ABuilder.CurrentPoint.Y - LLastCubic.Y)
          else
            LControl := ABuilder.CurrentPoint;
          LControl2 := TXcomSvgPoint.Make(LOrigin.X + LValues[0], LOrigin.Y + LValues[1]);
          ABuilder.CubicTo(LControl, LControl2, TXcomSvgPoint.Make(LOrigin.X + LValues[2], LOrigin.Y + LValues[3]));
          LLastCubic := LControl2;
        end;
      'Q':
        begin
          LControl := TXcomSvgPoint.Make(LOrigin.X + LValues[0], LOrigin.Y + LValues[1]);
          ABuilder.QuadTo(LControl, TXcomSvgPoint.Make(LOrigin.X + LValues[2], LOrigin.Y + LValues[3]));
          LLastQuad := LControl;
        end;
      'T':
        begin
          if CharInSet(LPrevious, ['Q', 'T']) then
            LControl := TXcomSvgPoint.Make(2 * ABuilder.CurrentPoint.X - LLastQuad.X,
              2 * ABuilder.CurrentPoint.Y - LLastQuad.Y)
          else
            LControl := ABuilder.CurrentPoint;
          ABuilder.QuadTo(LControl, TXcomSvgPoint.Make(LOrigin.X + LValues[0], LOrigin.Y + LValues[1]));
          LLastQuad := LControl;
        end;
      'A':
        begin
          LPoint := TXcomSvgPoint.Make(LOrigin.X + LValues[5], LOrigin.Y + LValues[6]);
          ABuilder.ArcTo(LValues[0], LValues[1], LValues[2], LFlagLarge, LFlagSweep, LPoint);
        end;
    end;
    LPrevious := UpCase(LCommand);
  end;
end;

end.
