{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the collision models by name (the interface)     }
{                                                                              }
{  The part of collisionModelManager->LoadModel( name ) the entity classes      }
{  need.                                                                       }
{  Written for this repository; licensed under the GNU General Public License, }
{  version 2 or later.                                                         }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Game.CollisionModels.Intf;

{$I DelphiDoom.D3Game.inc}

interface

type
  /// <summary>Loads a collision model by the name of a model</summary>
  ID3CollisionModels = interface
    ['{5C0E7A91-2F4B-4D38-8A66-3B19D7E50C24}']
    /// <summary>
    ///   idCollisionModelManager::LoadModel( name, false ): the handle of the loaded model of that name, else the one
    ///   of the <c>.cm</c> file beside the model, else the one converted from the ASE, LWO or MA file. 0 if there is
    ///   none
    /// </summary>
    function LoadModel(const AName: AnsiString): Integer;
  end;

implementation

end.
