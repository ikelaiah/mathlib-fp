program ReuseWorkers;

{$mode objfpc}{$H+}{$J-}

uses
  {$if defined(unix) and not defined(MFP_NO_THREAD_MANAGER)}cthreads,{$endif}
  SysUtils, AlgebraLib.DenseMatrices, AlgebraLib.DenseKernels;

const
  Size = 128;
var
  Team: TDenseDoubleTeam;
  Signals, Gains, Output: IDenseDoubleMatrix;
  Batch, I: Integer;
begin
  Signals := TDenseDoubleMatrix.Zeros(Size, Size);
  Gains := TDenseDoubleMatrix.Zeros(Size, Size);
  Output := TDenseDoubleMatrix.Zeros(Size, Size);
  for I := 0 to Size - 1 do Gains[I, I] := 1 + I;
  Team := TDenseDoubleTeam.Create(4);
  try
    for Batch := 1 to 8 do
    begin
      for I := 0 to Size - 1 do Signals[I, I] := Batch;
      Team.MultiplyInto(Signals, Gains, Output);
      for I := 0 to Size - 1 do
        if Output[I, I] <> Batch * (1 + I) then
          raise Exception.Create('Unexpected gain');
    end;
    WriteLn('Last scaled reading = ', Round(Output[Size - 1, Size - 1]));
    WriteLn('Products checked = 8');
  finally
    Team.Free;
  end;
  WriteLn('Worker reuse: success');
end.
