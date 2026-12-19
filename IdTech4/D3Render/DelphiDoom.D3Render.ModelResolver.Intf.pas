{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 render world - the models found by name (contract)       }
{                                                                              }
{  The part of renderModelManager->FindModel that is not a model of the .proc  }
{  file: a strategy that the render world asks for a name it does not have.   }
{  Written for the repository.                                                 }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Render.ModelResolver.Intf;

{$I DelphiDoom.D3Render.inc}

interface

uses
  DelphiDoom.D3Render.Types;

type
  /// <summary>
  ///   Finds a render model by its name (idRenderModelManager::FindModel for one kind of file: the particle systems
  ///   of a <c>.prt</c> name, for example). The same name gives the same model (the game compares the pointers).
  ///   A render world asks it through <c>ID3RenderModelResolution</c>
  /// </summary>
  ID3RenderModelResolver = interface
    ['{8A2F6C31-5D47-4E0B-B19A-7C3E2D58F401}']
    /// <summary>The model of the name, nil when the name is not of this kind</summary>
    function FindModel(const AName: AnsiString): ID3RenderModel;
  end;

implementation

end.
