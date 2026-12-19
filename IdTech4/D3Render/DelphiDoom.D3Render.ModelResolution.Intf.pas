{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 render world - the strategies of the models (contract)   }
{                                                                              }
{  The render world asks its strategies (ID3RenderModelResolver) for a name    }
{  that is not a model of the .proc file. Written for the repository.          }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Render.ModelResolution.Intf;

{$I DelphiDoom.D3Render.inc}

interface

uses
  DelphiDoom.D3Render.ModelResolver.Intf;

type
  /// <summary>
  ///   The strategies of a render world (get it with <c>Supports(World, ID3RenderModelResolution, Resolution)</c>):
  ///   <c>ID3RenderScenes.FindProcModel</c> asks them, in the order they were added, for a name the .proc file does
  ///   not have; the first model wins
  /// </summary>
  ID3RenderModelResolution = interface
    ['{8A2F6C31-5D47-4E0B-B19A-7C3E2D58F402}']
    /// <summary>Adds a strategy after the others (it lives as long as the world)</summary>
    procedure AddModelResolver(const AResolver: ID3RenderModelResolver);
    /// <summary>The number of strategies</summary>
    function NumModelResolvers: Integer;
  end;

implementation

end.
