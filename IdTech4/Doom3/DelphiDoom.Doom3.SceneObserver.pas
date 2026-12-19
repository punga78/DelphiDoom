{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 headless program - who looks at the views rendered       }
{                                                                              }
{  Written for this repository; licensed under the GNU General Public License, }
{  version 2 or later.                                                         }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Doom3.SceneObserver;

{$I DelphiDoom.Doom3.inc}

interface

uses
  DelphiDoom.D3Render.Types, DelphiDoom.D3Render.Frontend.Types;

type
  /// <summary>Called with every view the render summary renders and what the frontend made of it</summary>
  TD3SceneObserver = reference to procedure(const AView: TD3RenderView; const AScene: TD3SceneResult);

implementation

end.
