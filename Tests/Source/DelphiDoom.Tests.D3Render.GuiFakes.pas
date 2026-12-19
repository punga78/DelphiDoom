{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the guis drawn by the Doom 3 renderer - the fakes      }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Render.GuiFakes;

{$I DelphiDoom.D3Render.inc}

interface

uses
  System.SysUtils, System.Generics.Collections, DelphiDoom.Gui.Material.Intf, DelphiDoom.D3Render.RenderGui.Intf;

type
  /// <summary>A material of a gui with only a name (no image, no cinematic)</summary>
  TD3FakeGuiMaterial = class(TInterfacedObject, IGuiMaterial)
  strict private
    FName: AnsiString;
  public
    /// <summary>A material of that name</summary>
    constructor Create(const AName: AnsiString);
    /// <summary>The name given</summary>
    function GetName: AnsiString;
    /// <summary>0: no image</summary>
    function GetImageWidth: Integer;
    /// <summary>0: no image</summary>
    function GetImageHeight: Integer;
    /// <summary>0: no cinematic</summary>
    function GetCinematicLength: Integer;
    /// <summary>Nothing</summary>
    procedure UpdateCinematic(const ATime: Integer);
    /// <summary>Nothing</summary>
    procedure ResetCinematicTime(const ATime: Integer);
    /// <summary>False</summary>
    function IsDefaulted: Boolean;
    /// <summary>Nothing</summary>
    procedure SetGuiSort;
  end;

  /// <summary>
  ///   The materials by name: the same name gives the same object (the identity the gui model compares), '-' gives nil
  /// </summary>
  // stile-ok: S05 i finti delle gui stanno insieme: li usano le due fixture del gui model
  TD3FakeGuiMaterials = class(TInterfacedObject, IGuiMaterialLookup)
  strict private
    FMaterials: TDictionary<AnsiString, IGuiMaterial>;
  public
    /// <summary>No material yet</summary>
    constructor Create;
    /// <summary>Lets the materials go</summary>
    destructor Destroy; override;
    /// <summary>The material of the name, made the first time; nil for '-'</summary>
    function FindMaterial(const AName: AnsiString): IGuiMaterial;
  end;

  /// <summary>A gui that runs a procedure when it is redrawn and remembers the times</summary>
  TD3FakeRenderGui = class(TInterfacedObject, ID3RenderGui)
  strict private
    FOnRedraw: TProc<Integer>;
    FTimes: TList<Integer>;
  public
    /// <summary>AOnRedraw (may be nil) runs at every Redraw with the time</summary>
    constructor Create(const AOnRedraw: TProc<Integer>);
    /// <summary>Frees the list of the times</summary>
    destructor Destroy; override;
    /// <summary>Remembers the time and runs the procedure</summary>
    procedure Redraw(const ATime: Integer);
    /// <summary>The times of the redraws, in order</summary>
    property Times: TList<Integer> read FTimes;
  end;

implementation

{ TD3FakeGuiMaterial }

constructor TD3FakeGuiMaterial.Create(const AName: AnsiString);
begin
  inherited Create;
  FName := AName;
end;

function TD3FakeGuiMaterial.GetName: AnsiString;
begin
  Result := FName;
end;

function TD3FakeGuiMaterial.GetImageWidth: Integer;
begin
  Result := 0;
end;

function TD3FakeGuiMaterial.GetImageHeight: Integer;
begin
  Result := 0;
end;

function TD3FakeGuiMaterial.GetCinematicLength: Integer;
begin
  Result := 0;
end;

procedure TD3FakeGuiMaterial.UpdateCinematic(const ATime: Integer);
begin
end;

procedure TD3FakeGuiMaterial.ResetCinematicTime(const ATime: Integer);
begin
end;

function TD3FakeGuiMaterial.IsDefaulted: Boolean;
begin
  Result := False;
end;

procedure TD3FakeGuiMaterial.SetGuiSort;
begin
end;

{ TD3FakeGuiMaterials }

constructor TD3FakeGuiMaterials.Create;
begin
  inherited Create;
  FMaterials := TDictionary<AnsiString, IGuiMaterial>.Create;
end;

destructor TD3FakeGuiMaterials.Destroy;
begin
  FMaterials.Free;
  inherited Destroy;
end;

function TD3FakeGuiMaterials.FindMaterial(const AName: AnsiString): IGuiMaterial;
begin
  if AName = '-' then
    Exit(nil);
  if not FMaterials.TryGetValue(AName, Result) then
  begin
    Result := TD3FakeGuiMaterial.Create(AName);
    FMaterials.Add(AName, Result);
  end;
end;

{ TD3FakeRenderGui }

constructor TD3FakeRenderGui.Create(const AOnRedraw: TProc<Integer>);
begin
  inherited Create;
  FOnRedraw := AOnRedraw;
  FTimes := TList<Integer>.Create;
end;

destructor TD3FakeRenderGui.Destroy;
begin
  FTimes.Free;
  inherited Destroy;
end;

procedure TD3FakeRenderGui.Redraw(const ATime: Integer);
begin
  FTimes.Add(ATime);
  if Assigned(FOnRedraw) then
    FOnRedraw(ATime);
end;

end.
