/*
Premium QB-Phone by FiveM QBCore
For premium server buy visit here:
🌍 Website: https://fivem-qbcore.com
💬 Discord: https://discord.gg/qbcoreframework
*/

var CryptoMeta = ''
var CryptoName = ''
var formatter = new Intl.NumberFormat('en-US', {
    style: 'currency',
    currency: 'USD',
});

function GetCryptoWallet() {
    const pd = QB && QB.Phone && QB.Phone.Data ? QB.Phone.Data.PlayerData : null;
    const meta = pd && pd.metadata ? pd.metadata : null;
    const wallet = meta && meta.crypto && typeof meta.crypto === "object" ? meta.crypto : {};
    return wallet;
}

function GetCryptoBalance(wallet, coinMeta) {
    const value = Number(wallet && wallet[coinMeta] !== undefined ? wallet[coinMeta] : 0);
    return Number.isFinite(value) ? value : 0;
}

function ConfirmationFrame() {
    $('.spinner-input-frame').css("display", "flex");
    setTimeout(function () {
        $('.spinner-input-frame').css("display", "none");
        $('.checkmark-input-frame').css("display", "flex");
        setTimeout(function () {
            $('.checkmark-input-frame').css("display", "none");
        }, 2000)
    }, 1000)
}

function LoadCryptoCoins(){
    $.post('https://qb-phone/GetCryptosFromDegens', JSON.stringify({}), function(Jobs){
        $(".crypto-lists").html("");
        const CryptoType = GetCryptoWallet();
        let coins = [];
        if (Jobs && typeof Jobs === "object" && typeof Jobs.coins_json === "string") {
            try {
                const parsed = JSON.parse(Jobs.coins_json);
                if (Array.isArray(parsed)) coins = parsed;
            } catch (e) {
                console.error("qb-phone crypto: failed to parse coins_json", e);
                coins = [];
            }
        } else if (Array.isArray(Jobs)) {
            coins = Jobs;
        } else if (Jobs && typeof Jobs === "object") {
            coins = Object.values(Jobs);
        }

        for (const [k, v] of Object.entries(coins)) {
            if (!v || typeof v !== "object" || !v.metadata || v.value === undefined) {
                continue;
            }
            var Crypto = v.metadata;
            var CurrentBalance = GetCryptoBalance(CryptoType, Crypto);
            var CurrentValue = Number(v.value);
            if (!Number.isFinite(CurrentValue)) CurrentValue = 0;

            if (v.sell && v.purchase){
                var AddOption = '<div class="crypto-list" id="crypto-id"><span class="crypto-icon"><i class="'+v.icon+'"></i></span> <span class="crypto-label">'+v.label+'</span> <span class="crypto-value">'+CurrentBalance+'</span>' +
                '<div class="crypto-block">' +
                    '<div class="crypto-abbrev"><i class="fas fa-id-card"></i>'+v.abbrev+' ('+k+')</div>' +
                    '<div class="crypto-extralabel"><i class="fas fa-tag"></i>'+v.label+'</div>' +
                    '<div class="crypto-current"><i class="fas fa-money-check-alt"></i>'+CurrentBalance+'</div>' +
                    '<div class="crypto-cost"><i class="fas fa-chart-bar"></i>'+formatter.format(CurrentValue)+'</div>' +
                    '<div class="crypto-box"><span class="crypto-box box-purchase" data-cryptometa="'+v.metadata+'" data-label="'+v.label+'" style="margin-left: 0.3vh;">PURCHASE</span><span class="crypto-box box-exchange" data-cryptometa="'+v.metadata+'" data-label="'+v.label+'" style = "margin-left: 0.9vh;">EXCHANGE</span><span class="crypto-box box-sell" data-cryptometa="'+v.metadata+'" data-label="'+v.label+'" style = "margin-left: 0.8vh;">SELL</span></div>' +
                    '</div>' +
                '</div>';
            }
            else if (v.purchase){
                var AddOption = '<div class="crypto-list" id="crypto-id"><span class="crypto-icon"><i class="'+v.icon+'"></i></span> <span class="crypto-label">'+v.label+'</span> <span class="crypto-value">'+CurrentBalance+'</span>' +
                '<div class="crypto-block">' +
                    '<div class="crypto-abbrev"><i class="fas fa-id-card"></i>'+v.abbrev+' ('+k+')</div>' +
                    '<div class="crypto-extralabel"><i class="fas fa-tag"></i>'+v.label+'</div>' +
                    '<div class="crypto-current"><i class="fas fa-money-check-alt"></i>'+CurrentBalance+'</div>' +
                    '<div class="crypto-cost"><i class="fas fa-chart-bar"></i>'+formatter.format(CurrentValue)+'</div>' +
                    '<div class="crypto-box"><span class="crypto-box box-purchase" data-cryptometa="'+v.metadata+'" data-label="'+v.label+'" style="margin-left: 1.9vh;">PURCHASE</span><span class="crypto-box box-exchange" data-cryptometa="'+v.metadata+'" data-label="'+v.label+'" style = "margin-left: 1.1vh;">EXCHANGE</span></div>' +
                    '</div>' +
                '</div>';
            }else if (v.sell){
                var AddOption = '<div class="crypto-list" id="crypto-id"><span class="crypto-icon"><i class="'+v.icon+'"></i></span> <span class="crypto-label">'+v.label+'</span> <span class="crypto-value">'+CurrentBalance+'</span>' +
                '<div class="crypto-block">' +
                    '<div class="crypto-abbrev"><i class="fas fa-id-card"></i>'+v.abbrev+' ('+k+')</div>' +
                    '<div class="crypto-extralabel"><i class="fas fa-tag"></i>'+v.label+'</div>' +
                    '<div class="crypto-current"><i class="fas fa-money-check-alt"></i>'+CurrentBalance+'</div>' +
                    '<div class="crypto-cost"><i class="fas fa-chart-bar"></i>'+formatter.format(CurrentValue)+'</div>' +
                    '<div class="crypto-box"><span class="crypto-box box-exchange" data-cryptometa="'+v.metadata+'" data-label="'+v.label+'" style = "margin-left: 3.5vh;">EXCHANGE</span><span class="crypto-box box-sell" data-cryptometa="'+v.metadata+'" data-label="'+v.label+'" style = "margin-left: 0.9vh;">SELL</span></div>' +
                    '</div>' +
                '</div>';
            }else{
                var AddOption = '<div class="crypto-list" id="crypto-id" ><span class="crypto-icon"><i class="'+v.icon+'"></i></span> <span class="crypto-label">'+v.label+'</span> <span class="crypto-value">'+CurrentBalance+'</span>' +
                '<div class="crypto-block">' +
                    '<div class="crypto-abbrev"><i class="fas fa-id-card"></i>'+v.abbrev+' ('+k+')</div>' +
                    '<div class="crypto-extralabel"><i class="fas fa-tag"></i>'+v.label+'</div>' +
                    '<div class="crypto-current"><i class="fas fa-money-check-alt"></i>'+CurrentBalance+'</div>' +
                    '<div class="crypto-cost"><i class="fas fa-chart-bar"></i>'+formatter.format(CurrentValue)+'</div>' +
                    '<div class="crypto-box"><span class="crypto-box box-exchange" data-cryptometa="'+v.metadata+'" data-label="'+v.label+'" style = "margin-left: 5.2vh;">EXCHANGE</span></div>' +
                    '</div>' +
                '</div>';
            }
            
            $('.crypto-lists').append(AddOption);
        }
    });
};

$(document).ready(function(){
    $("#crypto-search").on("keyup", function() {
        var value = $(this).val().toLowerCase();
        $(".crypto-list").filter(function() {
          $(this).toggle($(this).text().toLowerCase().indexOf(value) > -1);
        });
    });
});

$(document).on('click', '.crypto-list', function(e){
    e.preventDefault();

    $(this).find(".crypto-block").toggle();
});

$(document).on('click', '.box-purchase', function(e){
    e.preventDefault();
    ClearInputNew()
    CryptoMeta = $(this).data('cryptometa')
    CryptoName = $(this).data('label')
    $('#crypto-purchase-tab').fadeIn(350);
});

$(document).on('click', '#crypto-send-purchase', function(e){
    e.preventDefault();
    var crypto = CryptoMeta;
    var amount = parseInt($(".crypto-amount").val(), 10);
    if(Number.isFinite(amount) && amount > 0){
        setTimeout(function(){
            ConfirmationFrame()
        }, 150);
        $.post('https://qb-phone/BuyCrypto', JSON.stringify({
            metadata: crypto,
            amount: amount,
        }));
    }
    ClearInputNew()
    $('#crypto-purchase-tab').fadeOut(350);
});

$(document).on('click', '.box-exchange', function(e){
    e.preventDefault();
    ClearInputNew()
    CryptoMeta = $(this).data('cryptometa')
    CryptoName = $(this).data('label')
    $('#crypto-exchange-tab').fadeIn(350);
});

$(document).on('click', '#crypto-send-exchange', function(e){
    e.preventDefault();
    var crypto = CryptoMeta;
    var amount = parseInt($(".crypto-amount-exchange").val(), 10);
    var stateid = parseInt($(".crypto-stateid-exchange").val(), 10);
    var CryptoType = GetCryptoWallet();
    var Balance = GetCryptoBalance(CryptoType, crypto);
    if(Number.isFinite(amount) && amount > 0 && Number.isFinite(stateid) && stateid > 0){
        if (Balance - amount >= 0){
            setTimeout(function(){
                ConfirmationFrame()
            }, 150);
            $.post('https://qb-phone/ExchangeCrypto', JSON.stringify({
                metadata: crypto,
                amount: amount,
                stateid: stateid,
            }));
        }else{
            QB.Phone.Notifications.Add("fas fa-chart-line", "WALLET", "You don\'t have that much crypto", "#D3B300");
        }
    }
    ClearInputNew()
    $('#crypto-exchange-tab').fadeOut(350);
});

$(document).on('click', '.box-sell', function(e){
    e.preventDefault();
    ClearInputNew()
    CryptoMeta = $(this).data('cryptometa')
    CryptoName = $(this).data('label')
    $('#crypto-sell-tab').fadeIn(350);
});

$(document).on('click', '#crypto-send-sell', function(e){
    e.preventDefault();
    var crypto = CryptoMeta;
    var amount = parseInt($(".crypto-amount-sell").val(), 10);
    var CryptoType = GetCryptoWallet();
    var Balance = GetCryptoBalance(CryptoType, crypto);
    if(Number.isFinite(amount) && amount > 0){
        if (Balance - amount >= 0){
            setTimeout(function(){
                ConfirmationFrame()
            }, 150);
            $.post('https://qb-phone/SellCrypto', JSON.stringify({
                metadata: crypto,
                amount: amount,
            }));
        }else{
            QB.Phone.Notifications.Add("fas fa-chart-line", "WALLET", "You don\'t have that much crypto", "#D3B300");
        }
    }
    ClearInputNew()
    $('#crypto-sell-tab').fadeOut(350);
});
