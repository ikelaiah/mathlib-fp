unit TestVectorViews;

{$mode objfpc}{$H+}{$J-}

interface

uses
  SysUtils, Math, fpcunit, testregistry, AlgebraLib.Vectors;

type
  TTestVectorViews = class(TTestCase)
  published
    procedure TestChannels;
    procedure TestSliceBounds;
    procedure TestEmpty;
    procedure TestLifetime;
    procedure TestOverlap;
    procedure TestReuse;
    procedure TestSelectedOnly;
    procedure TestLateFailure;
    procedure TestReductionAccuracy;
    procedure TestSelectionGrid;
  end;

implementation

procedure TTestVectorViews.TestChannels;
var
  A: TRealVector;
  V: TRealVectorView;
  procedure Reject(Index, Width: SizeInt);
  begin
    try
      V := TRealVectorView.Channel(A, Index, Width);
      Fail('accepted invalid channel');
    except on EVectorError do ; end;
  end;
begin
  A := TRealVector.Create(1, 2, 3, 4, 5, 6);
  V := TRealVectorView.Channel(A, 1, 3);
  AssertEquals(2, V.Count);
  AssertEquals(2.0, V.At(0));
  AssertEquals(5.0, V.At(1));
  Reject(0, 0);
  Reject(-1, 2);
  Reject(2, 2);
  Reject(0, 4);
  Reject(0, High(SizeInt));
end;

procedure TTestVectorViews.TestSliceBounds;
var
  A: TRealVector;
  V: TRealVectorView;
  procedure Reject(First, N, Step: SizeInt);
  begin
    try
      V := TRealVectorView.Slice(A, First, N, Step);
      Fail('accepted invalid slice');
    except on EVectorError do ; end;
  end;
begin
  A := TRealVector.Create(4, 8, 12);
  Reject(-1, 1, 1);
  Reject(0, -1, 1);
  Reject(0, 0, 0);
  Reject(3, 1, 1);
  Reject(4, 0, -1);
  Reject(0, 3, 2);
  Reject(1, 2, -2);
  Reject(0, High(SizeInt), High(SizeInt));
  Reject(2, 2, Low(SizeInt));
  V := TRealVectorView.Slice(A, 1, 1, Low(SizeInt));
  AssertEquals(8.0, V.At(0));
  V := TRealVectorView.Slice(A, 1, 1, High(SizeInt));
  AssertEquals(8.0, V.At(0));
  V := TRealVectorView.Slice(A, 2, 2, -2);
  AssertEquals(4.0, V.At(1));
  try V.At(-1); Fail('negative index'); except on EVectorError do ; end;
  try V.At(2); Fail('past end'); except on EVectorError do ; end;
end;

procedure TTestVectorViews.TestEmpty;
var
  V: TRealVectorView;
  D: TRealVector;
begin
  V := Default(TRealVectorView);
  AssertEquals(0, V.Count);
  AssertEquals(0.0, V.Sum);
  AssertEquals(0.0, V.Norm2);
  try V.Mean; Fail('empty mean'); except on EVectorError do ; end;
  V := TRealVectorView.Channel(nil, 3, 4);
  AssertEquals(0, V.Count);
  D := TRealVector.Create(2);
  V := TRealVectorView.Slice(D, 1, 0, -1);
  V.CopyInto(D);
  AssertEquals(0, Length(D));
  D := TRealVector.Create(1);
  V.ScaleInto(3, D);
  AssertEquals(0, Length(D));
end;

function LocalChannel: TRealVectorView;
var
  Local: TRealVector;
begin
  Local := TRealVector.Create(1, 2, 3, 4);
  Result := TRealVectorView.Channel(Local, 1, 2);
end;

procedure TTestVectorViews.TestLifetime;
var
  V, Other: TRealVectorView;
  A, Snapshot: TRealVector;
begin
  V := LocalChannel;
  AssertEquals(6.0, V.Sum);
  A := TRealVector.Create(1, 2, 3, 4);
  V := TRealVectorView.Channel(A, 0, 2);
  Other := V;
  V := Default(TRealVectorView);
  Snapshot := Other.ToVector;
  A[0] := 9;
  AssertEquals('live alias', 9.0, Other.At(0));
  AssertEquals('snapshot', 1.0, Snapshot[0]);
  SetLength(A, 1);
  A[0] := 7;
  A := nil;
  AssertEquals('retained storage', 12.0, Other.Sum);
end;

procedure TTestVectorViews.TestOverlap;
var
  A, D: TRealVector;
  V: TRealVectorView;
begin
  A := TRealVector.Create(1, 2, 3, 4);
  D := A;
  V := TRealVectorView.Channel(A, 0, 2);
  try V.CopyInto(D); Fail('alias resized'); except on EVectorError do ; end;
  AssertTrue(Pointer(A) = Pointer(D));
  V := TRealVectorView.Slice(A, 3, 4, -1);
  try V.ScaleInto(2, A); Fail('source overwritten'); except on EVectorError do ; end;
  AssertEquals(1.0, A[0]);
  AssertEquals(4.0, A[3]);
end;

procedure TTestVectorViews.TestReuse;
var
  A, D, Alias: TRealVector;
  V: TRealVectorView;
begin
  A := TRealVector.Create(3, 4, 5);
  V := TRealVectorView.Slice(A, 2, 3, -1);
  D := TRealVector.Create(2, 4, 6);
  Alias := D;
  V.ScaleInto(D[0], D);
  AssertTrue('reuse', Pointer(D) = Pointer(Alias));
  AssertEquals(10.0, Alias[0]);
  AssertEquals(6.0, Alias[2]);
  V.CopyInto(D);
  AssertEquals(5.0, Alias[0]);
  AssertEquals(3.0, Alias[2]);
  D := TRealVector.Create(3);
  V.ScaleInto(D[0], D);
  AssertEquals(15.0, D[0]);
  AssertEquals(9.0, D[2]);
end;

procedure TTestVectorViews.TestSelectedOnly;
var
  A, D: TRealVector;
  V: TRealVectorView;
begin
  A := TRealVector.Create(NaN, 3, Infinity, 4);
  V := TRealVectorView.Channel(A, 1, 2);
  AssertEquals(3.5, V.Mean);
  AssertEquals(5.0, V.Norm2);
  V.ScaleInto(-2, D);
  AssertEquals(-8.0, D[1]);
  V := TRealVectorView.Channel(A, 0, 2);
  PQWord(@A[0])^ := QWord($7FF8000000000005);
  V.CopyInto(D);
  AssertTrue(PQWord(@D[0])^ = PQWord(@A[0])^);
  try V.Sum; Fail('nonfinite sum'); except on EVectorError do ; end;
  try V.Norm2; Fail('nonfinite norm'); except on EVectorError do ; end;
end;

procedure TTestVectorViews.TestLateFailure;
var
  A, D, Alias: TRealVector;
  V: TRealVectorView;
begin
  D := TRealVector.Create(19);
  Alias := D;
  A := TRealVector.Create(3, 4, 5, Infinity);
  V := TRealVectorView.Channel(A, 1, 2);
  try V.ScaleInto(3, D); Fail('invalid last sample'); except on EVectorError do ; end;
  AssertTrue('resized too early', Pointer(Alias) = Pointer(D));
  A[3] := 2;
  try V.ScaleInto(NaN, D); Fail('invalid factor'); except on EVectorError do ; end;
  AssertEquals(1, Length(D));
  AssertEquals(19.0, D[0]);
end;

procedure TTestVectorViews.TestReductionAccuracy;
var
  A: TRealVector;
  V: TRealVectorView;
begin
  A := TRealVector.Create(1e20, 1, -1e20);
  V := TRealVectorView.Slice(A, 0, 3, 1);
  AssertEquals('compensated', 1.0, V.Sum);
  AssertEquals(0.33333333333333333333, V.Mean, 1e-15);
  A[0] := 3e200;
  A[1] := 4e200;
  V := TRealVectorView.Slice(A, 0, 2, 1);
  AssertEquals(1.0, V.Norm2 / 5e200, 1e-14);
  A[0] := 3e-200;
  A[1] := 4e-200;
  AssertEquals(1.0, V.Norm2 / 5e-200, 1e-14);
end;

procedure TTestVectorViews.TestSelectionGrid;
var
  A, Expected, D: TRealVector;
  V: TRealVectorView;
  First, Step, N, Position, I: Integer;
begin
  SetLength(A, 31);
  for I := 0 to High(A) do A[I] := (I * 17 mod 23) - 11;
  for First := 0 to High(A) do
    for Step := -8 to 8 do
    begin
      if Step = 0 then Continue;
      Position := First;
      N := 0;
      while (Position >= 0) and (Position < Length(A)) do
      begin
        Inc(N);
        SetLength(Expected, N);
        Expected[N - 1] := A[Position];
        V := TRealVectorView.Slice(A, First, N, Step);
        AssertEquals(N, V.Count);
        AssertEquals(TVectorKit.Sum(Expected), V.Sum);
        AssertEquals(TVectorKit.Mean(Expected), V.Mean);
        AssertEquals(TVectorKit.Norm2(Expected), V.Norm2);
        V.ScaleInto(-0.5, D);
        for I := 0 to N - 1 do
        begin
          AssertEquals(Expected[I], V.At(I));
          AssertEquals(-0.5 * Expected[I], D[I]);
        end;
        Inc(Position, Step);
      end;
    end;
end;

initialization
  RegisterTest(TTestVectorViews);
end.
