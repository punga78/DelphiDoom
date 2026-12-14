{******************************************************************************}
{                                                                              }
{  DelphiDoom: xcom surface library - the enlargement of a picture with        }
{  smooth edges (Scale2x, Scale3x, Scale4x: the EPX family), issue 207         }
{  Derived from OpenXcom (the OpenXcom Developers), available under the GNU    }
{  General Public License, version 3 or (at your option) any later version;    }
{  see Games\XcomFormats\README.md for the license of this unit                }
{                                                                              }
{******************************************************************************}
// stile-ok: S03 the Games\Xcom libraries have no shared include file
unit DelphiDoom.XcomSurface.EdgeScaler;

interface

uses
  System.SysUtils;

type
  /// <summary>
  ///   Enlarges a picture of 32 bit cells 2, 3 or 4 times with the rules of Scale2x and Scale3x (4 is Scale2x done
  ///   twice): every pixel of the result is one of the pixels of the source, chosen looking at which neighbours are
  ///   equal, so the diagonal edges come out smooth and no new value is made. A cell with the value HOLE is not part
  ///   of the picture: it stays a hole, and for its neighbours it does not exist (they see themselves in its place,
  ///   as at the border of the picture)
  /// </summary>
  TXcomEdgeScaler = class
  public
    const
      HOLE = 0;
      MIN_FACTOR = 2;
      MAX_FACTOR = 4;
    /// <summary>True for the factors Expand knows</summary>
    class function Supports(AFactor: Integer): Boolean; static;
    /// <summary>
    ///   Writes in ATarget (sized to hold AWidth * AFactor by AHeight * AFactor cells) the source enlarged. ASource
    ///   holds AWidth * AHeight cells, rows from the top
    /// </summary>
    /// <param name="AWork">The twice enlarged picture 4 goes through; kept by the caller from one call to the next
    /// so that nothing is allocated at every frame</param>
    class procedure Expand(AFactor: Integer; const ASource: TArray<Cardinal>; AWidth, AHeight: Integer;
      var ATarget, AWork: TArray<Cardinal>); static;
  strict private
    class procedure Expand2x(const ASource: TArray<Cardinal>; AWidth, AHeight: Integer;
      var ATarget: TArray<Cardinal>); static;
    class procedure Expand3x(const ASource: TArray<Cardinal>; AWidth, AHeight: Integer;
      var ATarget: TArray<Cardinal>); static;
    class function Neighbour(const ASource: TArray<Cardinal>; AWidth, AHeight, AX, AY: Integer;
      ACenter: Cardinal): Cardinal; static; inline;
  end;

implementation

const
  SBadFactor = 'Xcom: the edge scaler enlarges 2, 3 or 4 times';
  SBadSource = 'Xcom: the source of the edge scaler is smaller than its size';

class function TXcomEdgeScaler.Supports(AFactor: Integer): Boolean;
begin
  Result := (AFactor >= MIN_FACTOR) and (AFactor <= MAX_FACTOR);
end;

class procedure TXcomEdgeScaler.Expand(AFactor: Integer; const ASource: TArray<Cardinal>; AWidth, AHeight: Integer;
  var ATarget, AWork: TArray<Cardinal>);
begin
  if not Supports(AFactor) then
    raise EArgumentOutOfRangeException.Create(SBadFactor);
  if (AWidth <= 0) or (AHeight <= 0) or (Length(ASource) < AWidth * AHeight) then
    raise EArgumentException.Create(SBadSource);
  if Length(ATarget) < AWidth * AHeight * AFactor * AFactor then
    SetLength(ATarget, AWidth * AHeight * AFactor * AFactor);
  case AFactor of
    2:
      Expand2x(ASource, AWidth, AHeight, ATarget);
    3:
      Expand3x(ASource, AWidth, AHeight, ATarget);
  else
    if Length(AWork) < AWidth * AHeight * 4 then
      SetLength(AWork, AWidth * AHeight * 4);
    Expand2x(ASource, AWidth, AHeight, AWork);
    Expand2x(AWork, AWidth * 2, AHeight * 2, ATarget);
  end;
end;

class function TXcomEdgeScaler.Neighbour(const ASource: TArray<Cardinal>; AWidth, AHeight, AX, AY: Integer;
  ACenter: Cardinal): Cardinal;
begin
  if (AX < 0) or (AY < 0) or (AX >= AWidth) or (AY >= AHeight) then
    Exit(ACenter);
  Result := ASource[AY * AWidth + AX];
  if Result = HOLE then
    Result := ACenter;
end;

class procedure TXcomEdgeScaler.Expand2x(const ASource: TArray<Cardinal>; AWidth, AHeight: Integer;
  var ATarget: TArray<Cardinal>);
var
  LX: Integer;
  LY: Integer;
  LTop: Integer;
  LStride: Integer;
  LCenter: Cardinal;
  LUp: Cardinal;
  LLeft: Cardinal;
  LRight: Cardinal;
  LDown: Cardinal;
  LResult: array[0..3] of Cardinal;
begin
  LStride := AWidth * 2;
  for LY := 0 to AHeight - 1 do
    for LX := 0 to AWidth - 1 do
    begin
      LCenter := ASource[LY * AWidth + LX];
      LResult[0] := LCenter;
      LResult[1] := LCenter;
      LResult[2] := LCenter;
      LResult[3] := LCenter;
      if LCenter <> HOLE then
      begin
        LUp := Neighbour(ASource, AWidth, AHeight, LX, LY - 1, LCenter);
        LLeft := Neighbour(ASource, AWidth, AHeight, LX - 1, LY, LCenter);
        LRight := Neighbour(ASource, AWidth, AHeight, LX + 1, LY, LCenter);
        LDown := Neighbour(ASource, AWidth, AHeight, LX, LY + 1, LCenter);
        if (LUp <> LDown) and (LLeft <> LRight) then
        begin
          if LLeft = LUp then
            LResult[0] := LLeft;
          if LUp = LRight then
            LResult[1] := LRight;
          if LLeft = LDown then
            LResult[2] := LLeft;
          if LDown = LRight then
            LResult[3] := LRight;
        end;
      end;
      LTop := LY * 2 * LStride + LX * 2;
      ATarget[LTop] := LResult[0];
      ATarget[LTop + 1] := LResult[1];
      ATarget[LTop + LStride] := LResult[2];
      ATarget[LTop + LStride + 1] := LResult[3];
    end;
end;

class procedure TXcomEdgeScaler.Expand3x(const ASource: TArray<Cardinal>; AWidth, AHeight: Integer;
  var ATarget: TArray<Cardinal>);
var
  LX: Integer;
  LY: Integer;
  LRow: Integer;
  LTop: Integer;
  LStride: Integer;
  LIndex: Integer;
  // the 3 x 3 neighbourhood: A B C / D E F / G H I
  LA: Cardinal;
  LB: Cardinal;
  LC: Cardinal;
  LD: Cardinal;
  LE: Cardinal;
  LF: Cardinal;
  LG: Cardinal;
  LH: Cardinal;
  LI: Cardinal;
  LResult: array[0..8] of Cardinal;
begin
  LStride := AWidth * 3;
  for LY := 0 to AHeight - 1 do
    for LX := 0 to AWidth - 1 do
    begin
      LE := ASource[LY * AWidth + LX];
      for LIndex := 0 to 8 do
        LResult[LIndex] := LE;
      if LE <> HOLE then
      begin
        LA := Neighbour(ASource, AWidth, AHeight, LX - 1, LY - 1, LE);
        LB := Neighbour(ASource, AWidth, AHeight, LX, LY - 1, LE);
        LC := Neighbour(ASource, AWidth, AHeight, LX + 1, LY - 1, LE);
        LD := Neighbour(ASource, AWidth, AHeight, LX - 1, LY, LE);
        LF := Neighbour(ASource, AWidth, AHeight, LX + 1, LY, LE);
        LG := Neighbour(ASource, AWidth, AHeight, LX - 1, LY + 1, LE);
        LH := Neighbour(ASource, AWidth, AHeight, LX, LY + 1, LE);
        LI := Neighbour(ASource, AWidth, AHeight, LX + 1, LY + 1, LE);
        if (LB <> LH) and (LD <> LF) then
        begin
          if LD = LB then
            LResult[0] := LD;
          if ((LD = LB) and (LE <> LC)) or ((LB = LF) and (LE <> LA)) then
            LResult[1] := LB;
          if LB = LF then
            LResult[2] := LF;
          if ((LD = LB) and (LE <> LG)) or ((LD = LH) and (LE <> LA)) then
            LResult[3] := LD;
          if ((LB = LF) and (LE <> LI)) or ((LH = LF) and (LE <> LC)) then
            LResult[5] := LF;
          if LD = LH then
            LResult[6] := LD;
          if ((LD = LH) and (LE <> LI)) or ((LH = LF) and (LE <> LG)) then
            LResult[7] := LH;
          if LH = LF then
            LResult[8] := LF;
        end;
      end;
      LTop := LY * 3 * LStride + LX * 3;
      for LRow := 0 to 2 do
      begin
        ATarget[LTop + LRow * LStride] := LResult[LRow * 3];
        ATarget[LTop + LRow * LStride + 1] := LResult[LRow * 3 + 1];
        ATarget[LTop + LRow * LStride + 2] := LResult[LRow * 3 + 2];
      end;
    end;
end;

end.
