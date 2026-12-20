{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 backend - the shadows of a light for the backend         }
{  (contract)                                                                  }
{                                                                              }
{  The point where the stencil shadows (slice 3) take the shadow surfaces of a }
{  light of the frontend into the view of the backend. Written for the         }
{  repository.                                                                 }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Backend.ShadowAdapter.Intf;

{$I DelphiDoom.D3Backend.inc}

interface

uses
  DelphiDoom.D3Render.Frontend.Types,
  DelphiDoom.D3Backend.View.Types,
  DelphiDoom.D3Backend.SpaceMap.Intf;

type
  /// <summary>
  ///   Puts the shadows of a light of the frontend (GlobalShadows and LocalShadows of TD3SceneLight: the shadow
  ///   volumes, turbo, static or prelight) into the light of the backend, with their shadow caches
  ///   (R_CreateVertexProgramShadowCache, R_CreatePrivateShadowCache). The scene adapter calls it for every light
  ///   after it has filled the rest of the light; without one, a light with shadows is an ED3BackendException
  /// </summary>
  ID3BackendShadowAdapter = interface
    ['{4E7B90D2-15C3-4A68-9F0E-B2D86C3A7159}']
    /// <summary>The shadows of ASceneLight in ALight; ASpaces gives the space of every entity of the view</summary>
    procedure AdaptShadows(const ASceneLight: TD3SceneLight; const ASpaces: ID3BackendSpaceMap;
      var ALight: TD3BackendLight);
    /// <summary>
    ///   A new frame (2026-12-20): the shadow caches of the frame before are forgotten; the scene adapter calls it from
    ///   its BeginFrame
    /// </summary>
    procedure BeginFrame;
  end;

implementation

end.
