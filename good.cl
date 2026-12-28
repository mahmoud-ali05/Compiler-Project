var total = 3 + 4 * 2;
var empty;
var f = 2.5;
var s = "hello";
var b = true;
if total > 10 then
  print("big");
else
  total = total * 2;
  print(total);
fi
if total <= 5 then fi
if b then print(1); fi
if total >= 1 then
  if total != 3 then print(total % 2); fi
fi
{
  var t = (total - 1) / 2;
  print(t);
  { }
  { var u = 1 - 2 - 3; print(u); }
}
{}
total = (1 + 2) * 3 == 9;
IF total THEN PRINT(total); FI
