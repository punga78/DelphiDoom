{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 render world - a static model read from a file (contract)}
{                                                                              }
{  What a static model of an ASE, LWO or MA file (idRenderModelStatic read by   }
{  InitFromFile) tells besides the surfaces: whether it is the default cube of }
{  a file that could not be read, and its vertexes and indexes. Written for    }
{  the repository.                                                             }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Render.StaticFileModel.Intf;

{$I DelphiDoom.D3Render.inc}

interface

type
  /// <summary>
  ///   A render model made from the static model of a file (<c>.ase</c>, <c>.lwo</c>, <c>.ma</c>): the summary of
  ///   the rendering tells it from the models of the .proc file and from the particle systems
  /// </summary>
  ID3StaticFileModel = interface
    ['{3D8B6E21-0F4A-4C97-A5E3-71B2C9D04F86}']
    /// <summary>
    ///   The file could not be read: the model is the default cube (idRenderModelStatic::MakeDefaultModel)
    /// </summary>
    function IsDefaultModel: Boolean;
    /// <summary>The vertexes of all the surfaces of the finished model (back sides included)</summary>
    function NumVertexes: Integer;
    /// <summary>The indexes of all the surfaces of the finished model (back sides included)</summary>
    function NumIndexes: Integer;
  end;

implementation

end.
