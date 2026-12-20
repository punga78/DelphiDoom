{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 backend - the shadows of the scene adapter  }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Backend.FakeShadowAdapter;

{$I DelphiDoom.D3Backend.inc}

interface

uses
  DelphiDoom.D3Render.Frontend.Types,
  DelphiDoom.D3Backend.View.Types,
  DelphiDoom.D3Backend.SpaceMap.Intf,
  DelphiDoom.D3Backend.ShadowAdapter.Intf;

type
  /// <summary>
  ///   ID3BackendShadowAdapter for the tests: puts nothing in the light (slice 3 is not here); it counts the calls,
  ///   the shadows and asks the space of every shadow (so that a prelight shadow adds the world space)
  /// </summary>
  TTestD3BackendShadowAdapter = class(TInterfacedObject, ID3BackendShadowAdapter)
  strict private
    FCalls: Integer;
    FShadows: Integer;
    FLastSpace: Integer;
  public
    /// <summary>Counts and asks the spaces</summary>
    procedure AdaptShadows(const ASceneLight: TD3SceneLight; const ASpaces: ID3BackendSpaceMap;
      var ALight: TD3BackendLight);
    /// <summary>Nothing to forget</summary>
    procedure BeginFrame;
    /// <summary>The lights adapted</summary>
    property Calls: Integer read FCalls;
    /// <summary>The shadows seen</summary>
    property Shadows: Integer read FShadows;
    /// <summary>The space of the last shadow</summary>
    property LastSpace: Integer read FLastSpace;
  end;

implementation

{ TTestD3BackendShadowAdapter }

procedure TTestD3BackendShadowAdapter.AdaptShadows(const ASceneLight: TD3SceneLight;
  const ASpaces: ID3BackendSpaceMap; var ALight: TD3BackendLight);
var
  LSurface: TD3DrawSurf;
begin
  Inc(FCalls);
  for LSurface in ASceneLight.GlobalShadows + ASceneLight.LocalShadows do
  begin
    Inc(FShadows);
    FLastSpace := ASpaces.SpaceOf(LSurface.EntityHandle);
  end;
end;

procedure TTestD3BackendShadowAdapter.BeginFrame;
begin
  // the fake keeps no cache
end;

end.
