pragma Singleton

import Quickshell
import Quickshell.Io
import QtQuick

Singleton {
  id: root

  readonly property var functions: ({
      sqrt: Math.sqrt,
      sin: Math.sin,
      cos: Math.cos,
      tan: Math.tan,
      log: Math.log10,
      ln: Math.log,
      abs: Math.abs,
      round: Math.round
    })
  readonly property var currencyNames: ({
      "$": "USD",
      dollar: "USD",
      dollars: "USD",
      "€": "EUR",
      euro: "EUR",
      euros: "EUR",
      "£": "GBP",
      pound: "GBP",
      pounds: "GBP",
      "¥": "JPY",
      yen: "JPY",
      "r$": "BRL",
      real: "BRL",
      reais: "BRL"
    })

  property var rates: ({}) // how much one euro is worth
  property string ratesDate: ""
  property bool failed: false

  // null if it isn't math. { text, note, currency }, the text is empty until there are rates
  function calculate(input) {
    const text = input.trim().toLowerCase();
    return /\d/.test(text) ? convert(text) ?? solve(text) : null;
  }

  function solve(text) {
    // a number alone isn't worth showing
    if (/^[\d.,\s]*$/.test(text)) {
      return null;
    }

    const value = evaluate(text);
    return value === null ? null : {
      text: format(value),
      note: "",
      currency: false
    };
  }

  // "30 usd to brl", "$30 in reais" or "2*15 usd brl"
  function convert(text) {
    const match = text.match(/^(r\$|[$€£¥])?\s*(.*?[\d)])\s*(?!(?:to|in)\s)(r\$|[$€£¥]|[a-z]+)?(?:\s+(?:to|in)\s+|\s+|\s*=\s*)(r\$|[$€£¥]|[a-z]+)$/);

    // one before or after the number, not both
    if (!match || !match[1] === !match[3]) {
      return null;
    }

    const [from, to] = [match[1] ?? match[3], match[4]].map(name => currencyNames[name] ?? name.toUpperCase());
    const amount = evaluate(match[2]);

    if (amount === null || from.length !== 3 || to.length !== 3) {
      return null;
    }

    if (ratesDate === "") {
      return {
        text: "",
        note: failed ? "Couldn't get the exchange rates" : "Getting the exchange rates",
        currency: true
      };
    }

    if (!rates[from] || !rates[to]) {
      return null;
    }

    const value = amount / rates[from] * rates[to];
    return {
      text: `${format(value, Math.abs(value) < 0.1 ? 4 : 2)} ${to}`,
      note: `Rate from ${Qt.formatDate(new Date(`${ratesDate}T12:00`), "d MMM")}`,
      currency: true
    };
  }

  function format(value, decimals = -1) {
    // 0.1 + 0.2 is 0.30000000000000004
    const text = decimals >= 0 ? value.toFixed(decimals) : `${Number(value.toPrecision(12))}`;

    if (text.includes("e")) {
      return text;
    }

    const [whole, rest] = text.split(".");
    return whole.replace(/\B(?=(\d{3})+$)/g, ",") + (rest ? `.${rest}` : "");
  }

  // each step handles what binds tighter first: sum > product > power > value
  function evaluate(text) {
    // 1,000 is a thousand and 1,5 is one and a half
    const clean = text.replace(/\d{1,3}(,\d{3})+(?![\d,])/g, number => number.replace(/,/g, "")).replace(/(\d),(\d)/g, "$1.$2").replace(/\*\*/g, "^");
    const tokens = clean.match(/\d+(\.\d+)?|\.\d+|[a-zπ]+|\S/g) ?? [];
    let position = 0;
    let percent = ""; // the tokens of the last one, like "4-6"

    function take(...options) {
      return options.includes(tokens[position]) ? tokens[position++] : null;
    }

    function sum() {
      let left = product();

      for (let sign = take("+", "-", "−"); sign; sign = take("+", "-", "−")) {
        const start = position;
        let right = product();

        // 200 + 10% is 220
        if (percent === `${start}-${position}`) {
          right *= left;
        }

        left = sign === "+" ? left + right : left - right;
      }

      return left;
    }

    function product() {
      let left = power();

      while (true) {
        if (take("*", "×", "x", "of")) {
          left *= power();
        } else if (take("/", "÷")) {
          left /= power();
        } else if (tokens[position] === "(") {
          left *= power(); // 2(3 + 4)
        } else {
          return left;
        }
      }
    }

    function power() {
      if (take("-", "−")) {
        return -power();
      }

      const base = value();
      return take("^") ? Math.pow(base, power()) : base;
    }

    function value() {
      const start = position;
      const result = single();

      if (take("%")) {
        percent = `${start}-${position}`;
        return result / 100;
      }

      return result;
    }

    // sqrt(100)% is a percentage of the root, not the root of 100%
    function single() {
      const token = tokens[position++] ?? "";
      let result = NaN;

      if (token === "(") {
        result = sum();

        if (!take(")") && position < tokens.length) {
          return NaN;
        }
      } else if (token === "pi" || token === "π") {
        result = Math.PI;
      } else if (Object.keys(root.functions).includes(token) && tokens[position] === "(") {
        result = root.functions[token](single());
      } else if (/^[\d.]+$/.test(token)) {
        result = Number(token);
      }

      return result;
    }

    const result = sum();
    return position >= tokens.length && isFinite(result) ? result : null;
  }

  // only downloads them again after 12 hours, the bank updates them once a day
  function refreshRates() {
    failed = false;
    downloader.running = true;
  }

  Process {
    id: downloader
    command: ["sh", "-c", `
      find "$1" -mmin -720 2> /dev/null | grep -q . && exit
      curl -sf --max-time 10 --create-dirs -o "$1.part" https://www.ecb.europa.eu/stats/eurofxref/eurofxref-daily.xml && mv "$1.part" "$1"
    `, "sh", Quickshell.cachePath("rates.xml")]
    onExited: exitCode => {
      root.failed = exitCode !== 0;
      ratesFile.reload();
    }
  }

  FileView {
    id: ratesFile
    path: Quickshell.cachePath("rates.xml")
    printErrors: false // it doesn't exist until the first time
    onLoaded: {
      const found = {
        EUR: 1
      };
      const lines = text().match(/currency='[A-Z]+' rate='[\d.]+'/g) ?? [];
      lines.map(line => line.split("'")).forEach(parts => found[parts[1]] = Number(parts[3]));
      root.rates = found;
      root.ratesDate = text().match(/time='([\d-]+)'/)?.[1] ?? "";
    }
  }
}
