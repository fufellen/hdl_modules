`ifndef INTERFACE_SPI
`define INTERFACE_SPI

interface interface_SPI #(
    // parameter 
    // USE_CS = 1 // есть случаи, где CS реализован отдельно
)();

    logic clk;
    logic miso;
    logic mosi;
    logic cs_n;

    // generate
    //   if(USE_CS) begin //: CS_Block // название блока для ModelSim (GoWin такое не пропускает)
    //     wire CS_n;
    //   end
    // endgenerate

    // // Функция для безопасного получения значения CS_n
    //     function logic get_CS_n();
    //       if (USE_CS) begin
    //         return CS_n;
    //       end else begin
    //         return 1'bz; // Возвращаем неопределенное значение, если CS_n не используется
    //       end
    //     endfunction

endinterface

`endif // INTERFACE_SPI