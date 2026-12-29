program ResamplingReferenceCheck;

{ Check the public API against generate_resampling_reference.py output.
  The reference stores unscaled taps between the input and output vectors. }
{$mode objfpc}{$H+}{$J-}

uses
  SysUtils, Math, MathBase.SharedTypes, EngineeringLib.DSP;

procedure Check(OK: Boolean; const Reason: string);
begin
  if not OK then raise Exception.Create(Reason);
end;

var
  F: Text;
  Cases, C, Up, Down, N, T, OpenN, FinalN, I, Pos, Step, Total: Integer;
  Stream: TPolyphaseResampler;
  X, Batch, Blocks: TDoubleArray;
  Expected, Diff, Worst: Double;
begin
  Check(ParamCount = 1, 'Expected the path to the decimal fixtures');
  AssignFile(F, ParamStr(1));
  Reset(F);
  ReadLn(F, Cases);
  Check(Cases > 0, 'No reference cases');
  Total := 0;
  Worst := 0;
  for C := 1 to Cases do
  begin
    ReadLn(F, Up, Down, N, T, OpenN, FinalN);
    SetLength(X, N);
    for I := 0 to N - 1 do ReadLn(F, X[I]);
    for I := 1 to T do ReadLn(F);
    Stream := TPolyphaseResampler.Create(Up, Down);
    Check(Stream.OutputCount(N) = OpenN, 'Open count');
    Check(Stream.OutputCount(N, True) = FinalN, 'Final count');
    Batch := TDSPKit.ResamplePolyphase(X, Up, Down);
    Check(Length(Batch) = FinalN, 'Batch length');
    Blocks := nil;
    Pos := 0;
    while Pos < N do
    begin
      Step := Min(N - Pos, 1 + (Pos * 7) mod 13);
      Blocks := Concat(Blocks, Stream.ProcessBlock(Copy(X, Pos, Step)));
      Inc(Pos, Step);
    end;
    Check(Length(Blocks) = OpenN, 'Block length');
    Blocks := Concat(Blocks, Stream.Flush);
    Check(Length(Blocks) = FinalN, 'Tail length');
    for I := 0 to FinalN - 1 do
    begin
      ReadLn(F, Expected);
      Diff := Abs(Batch[I] - Expected);
      Check(Diff <= 1e-11 * Max(1.0, Abs(Expected)), 'Decimal oracle mismatch');
      Check(Batch[I] = Blocks[I], 'Streaming mismatch');
      Worst := Max(Worst, Diff);
    end;
    Inc(Total, FinalN);
  end;
  CloseFile(F);
  WriteLn('Cases=', Cases, ' outputs=', Total, ' max error=', Worst);
end.
