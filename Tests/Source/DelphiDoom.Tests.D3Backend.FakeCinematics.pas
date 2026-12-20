{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 backend - the cinematics of the stages      }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Backend.FakeCinematics;

{$I DelphiDoom.D3Backend.inc}

// The pixels come from a linear congruential generator whose 32 bit products wrap on purpose, as the unsigned of the
// driver (harness_subviews.cpp)
{$Q-}
{$R-}

interface

uses
  System.Classes,
  System.Generics.Collections,
  DelphiDoom.D3Backend.Material.Intf,
  DelphiDoom.D3Backend.Cinematic.Types,
  DelphiDoom.D3Backend.Cinematic.Intf,
  DelphiDoom.D3Backend.Cinematics.Intf;

type
  /// <summary>
  ///   ID3BackendCinematics for the tests: the cinematic of a stage is the fake idCinematic of harness_subviews.cpp
  ///   (ImageForTime writes CINEMATIC &lt;ms&gt; and gives Width x Height pixels made from the seed plus the time, or no
  ///   image when the width is 0)
  /// </summary>
  TTestD3BackendCinematics = class(TInterfacedObject, ID3BackendCinematics)
  strict private
    FLines: TStrings;
    FCinematics: TDictionary<AnsiString, ID3BackendCinematic>;
    class function KeyOf(const AName: AnsiString; const AStageIndex: Integer): AnsiString; static;
  public
    /// <summary>The lines are not owned</summary>
    constructor Create(const ALines: TStrings);
    destructor Destroy; override;
    /// <summary>Gives the stage of the material a cinematic of AWidth x AHeight pixels from ASeed</summary>
    procedure Add(const AMaterialName: AnsiString; const AStageIndex, AWidth, AHeight: Integer; const ASeed: Cardinal);
    /// <summary>The cinematic of the stage, nil if none was added</summary>
    function CinematicOf(const AMaterial: ID3BackendMaterial; const AStageIndex: Integer): ID3BackendCinematic;
  end;

implementation

uses
  System.SysUtils;

type
  /// <summary>The fake idCinematic of a stage</summary>
  TTestD3BackendCinematic = class(TInterfacedObject, ID3BackendCinematic)
  strict private
    FLines: TStrings;
    FWidth: Integer;
    FHeight: Integer;
    FSeed: Cardinal;
  public
    constructor Create(const ALines: TStrings; const AWidth, AHeight: Integer; const ASeed: Cardinal);
    function ImageForTime(const AMilliseconds: Integer): TD3BackendCinematicFrame;
  end;

{ TTestD3BackendCinematic }

constructor TTestD3BackendCinematic.Create(const ALines: TStrings; const AWidth, AHeight: Integer;
  const ASeed: Cardinal);
begin
  inherited Create;
  FLines := ALines;
  FWidth := AWidth;
  FHeight := AHeight;
  FSeed := ASeed;
end;

function TTestD3BackendCinematic.ImageForTime(const AMilliseconds: Integer): TD3BackendCinematicFrame;
var
  LState: Cardinal;
  LIndex: Integer;
begin
  Result := Default(TD3BackendCinematicFrame);
  FLines.Add(Format('CINEMATIC %d', [AMilliseconds]));
  if FWidth <= 0 then
    Exit;
  SetLength(Result.Pixels, FWidth * FHeight * 4);
  LState := FSeed + Cardinal(AMilliseconds);
  for LIndex := 0 to High(Result.Pixels) do
  begin
    LState := LState * 1103515245 + 12345;
    Result.Pixels[LIndex] := Byte((LState shr 16) and 255);
  end;
  Result.Width := FWidth;
  Result.Height := FHeight;
end;

{ TTestD3BackendCinematics }

constructor TTestD3BackendCinematics.Create(const ALines: TStrings);
begin
  inherited Create;
  FLines := ALines;
  FCinematics := TDictionary<AnsiString, ID3BackendCinematic>.Create;
end;

destructor TTestD3BackendCinematics.Destroy;
begin
  FCinematics.Free;
  inherited Destroy;
end;

class function TTestD3BackendCinematics.KeyOf(const AName: AnsiString; const AStageIndex: Integer): AnsiString;
begin
  Result := AName + AnsiChar('#') + AnsiString(IntToStr(AStageIndex));
end;

procedure TTestD3BackendCinematics.Add(const AMaterialName: AnsiString; const AStageIndex, AWidth, AHeight: Integer;
  const ASeed: Cardinal);
begin
  FCinematics.AddOrSetValue(KeyOf(AMaterialName, AStageIndex), TTestD3BackendCinematic.Create(FLines, AWidth,
    AHeight, ASeed));
end;

function TTestD3BackendCinematics.CinematicOf(const AMaterial: ID3BackendMaterial;
  const AStageIndex: Integer): ID3BackendCinematic;
begin
  if not FCinematics.TryGetValue(KeyOf(AMaterial.Name, AStageIndex), Result) then
    Result := nil;
end;

end.
