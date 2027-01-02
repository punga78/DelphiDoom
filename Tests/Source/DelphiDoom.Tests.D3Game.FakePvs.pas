{******************************************************************************}
{                                                                              }
{  DelphiDoom: a PVS for the tests that keeps what it is asked                 }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.FakePvs;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.D3Game.PVS.Types, DelphiDoom.D3Game.PVS.Intf;

type
  /// <summary>
  ///   An <c>ID3PVS</c> whose sets hold the points with a positive x and the areas below 2; it counts what is made
  ///   and what is given back
  /// </summary>
  TD3FakePvs = class(TInterfacedObject, ID3PVS)
  strict private
    FInitCount, FShutdownCount, FHeldCount: Integer;
    FHasAreas: Boolean;
    FReady: Boolean;
    function Hold: TD3PVSHandle;
  public
    /// <summary>A PVS over a map with or without areas</summary>
    constructor Create(const AHasAreas: Boolean);
    /// <summary>idPVS::Init of the fake</summary>
    procedure Init;
    /// <summary>idPVS::Shutdown of the fake</summary>
    procedure Shutdown;
    /// <summary>Ready with areas, after Init</summary>
    function IsReady: Boolean;
    /// <summary>Four areas</summary>
    function NumAreas: Integer;
    /// <summary>No area</summary>
    function GetPVSArea(const APoint: TIdVec3): Integer;
    /// <summary>No area</summary>
    function GetPVSAreas(const AMins, AMaxs: TIdVec3; var AAreas: TArray<Integer>; const AMaxAreas: Integer): Integer;
    /// <summary>One more set held</summary>
    function SetupCurrentPVS(const ASource: TIdVec3; const AType: TD3PVSType): TD3PVSHandle; overload;
    /// <summary>One more set held</summary>
    function SetupCurrentPVS(const AMins, AMaxs: TIdVec3; const AType: TD3PVSType): TD3PVSHandle; overload;
    /// <summary>One more set held</summary>
    function SetupCurrentPVS(const ASourceArea: Integer; const AType: TD3PVSType): TD3PVSHandle; overload;
    /// <summary>One more set held</summary>
    function SetupCurrentPVS(const ASourceAreas: TArray<Integer>; const ACount: Integer;
      const AType: TD3PVSType): TD3PVSHandle; overload;
    /// <summary>One more set held</summary>
    function MergeCurrentPVS(const APVS1, APVS2: TD3PVSHandle): TD3PVSHandle;
    /// <summary>One set less</summary>
    procedure FreeCurrentPVS(const AHandle: TD3PVSHandle);
    /// <summary>The points with a positive x</summary>
    function InCurrentPVS(const AHandle: TD3PVSHandle; const ATarget: TIdVec3): Boolean; overload;
    /// <summary>The boxes with something at a positive x</summary>
    function InCurrentPVS(const AHandle: TD3PVSHandle; const AMins, AMaxs: TIdVec3): Boolean; overload;
    /// <summary>The areas below 2</summary>
    function InCurrentPVS(const AHandle: TD3PVSHandle; const ATargetArea: Integer): Boolean; overload;
    /// <summary>One of the areas is below 2</summary>
    function InCurrentPVS(const AHandle: TD3PVSHandle; const ATargetAreas: TArray<Integer>;
      const ACount: Integer): Boolean; overload;
    /// <summary>How many times Init was asked</summary>
    property InitCount: Integer read FInitCount;
    /// <summary>How many times Shutdown was asked</summary>
    property ShutdownCount: Integer read FShutdownCount;
    /// <summary>The sets not given back</summary>
    property HeldCount: Integer read FHeldCount;
  end;

implementation

const
  AREA_COUNT = 4;
  FIRST_HIDDEN_AREA = 2;

constructor TD3FakePvs.Create(const AHasAreas: Boolean);
begin
  inherited Create;
  FHasAreas := AHasAreas;
end;

function TD3FakePvs.Hold: TD3PVSHandle;
begin
  Result.I := FHeldCount;
  Result.H := 1;
  Inc(FHeldCount);
end;

procedure TD3FakePvs.Init;
begin
  Inc(FInitCount);
  FReady := FHasAreas;
end;

procedure TD3FakePvs.Shutdown;
begin
  Inc(FShutdownCount);
  FReady := False;
end;

function TD3FakePvs.IsReady: Boolean;
begin
  Result := FReady;
end;

function TD3FakePvs.NumAreas: Integer;
begin
  Result := AREA_COUNT;
end;

function TD3FakePvs.GetPVSArea(const APoint: TIdVec3): Integer;
begin
  Result := -1;
end;

function TD3FakePvs.GetPVSAreas(const AMins, AMaxs: TIdVec3; var AAreas: TArray<Integer>;
  const AMaxAreas: Integer): Integer;
begin
  Result := 0;
end;

function TD3FakePvs.SetupCurrentPVS(const ASource: TIdVec3; const AType: TD3PVSType): TD3PVSHandle;
begin
  Result := Hold;
end;

function TD3FakePvs.SetupCurrentPVS(const AMins, AMaxs: TIdVec3; const AType: TD3PVSType): TD3PVSHandle;
begin
  Result := Hold;
end;

function TD3FakePvs.SetupCurrentPVS(const ASourceArea: Integer; const AType: TD3PVSType): TD3PVSHandle;
begin
  Result := Hold;
end;

function TD3FakePvs.SetupCurrentPVS(const ASourceAreas: TArray<Integer>; const ACount: Integer;
  const AType: TD3PVSType): TD3PVSHandle;
begin
  Result := Hold;
end;

function TD3FakePvs.MergeCurrentPVS(const APVS1, APVS2: TD3PVSHandle): TD3PVSHandle;
begin
  Result := Hold;
end;

procedure TD3FakePvs.FreeCurrentPVS(const AHandle: TD3PVSHandle);
begin
  Dec(FHeldCount);
end;

function TD3FakePvs.InCurrentPVS(const AHandle: TD3PVSHandle; const ATarget: TIdVec3): Boolean;
begin
  Result := ATarget.X > 0;
end;

function TD3FakePvs.InCurrentPVS(const AHandle: TD3PVSHandle; const AMins, AMaxs: TIdVec3): Boolean;
begin
  Result := AMaxs.X > 0;
end;

function TD3FakePvs.InCurrentPVS(const AHandle: TD3PVSHandle; const ATargetArea: Integer): Boolean;
begin
  Result := ATargetArea < FIRST_HIDDEN_AREA;
end;

function TD3FakePvs.InCurrentPVS(const AHandle: TD3PVSHandle; const ATargetAreas: TArray<Integer>;
  const ACount: Integer): Boolean;
var
  LIndex: Integer;
begin
  Result := False;
  for LIndex := 0 to ACount - 1 do
    Result := Result or InCurrentPVS(AHandle, ATargetAreas[LIndex]);
end;

end.
