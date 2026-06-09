`ifndef _validator_
`define _validator_
`include "../../machine_header.sv"

/*
	проверка наличия корректного заголовка и терминатора у пакета
*/
module validator #( parameter
	BYTE_PER_PACKET = 18,
	HEADER = 16'hFFFE,
	TERMINATOR = 16'hFF9B,
	SRVC_BTS = 2 // служебные байты - 2 в начале и 2 в конце
)(
    input
        logic 
            clk,
            ndl_chk_pck, // check pack
			uint8_t [0:BYTE_PER_PACKET - 1] pck,

    output
        logic ndl_pck_vld = 0,
        uint8_t [0:(BYTE_PER_PACKET - SRVC_BTS*2) - 1] pck_pload = '{default: 'bz}
);

	wire uint8_t [SRVC_BTS-1:0]pck_hd = pck[0 +: SRVC_BTS];
	wire uint8_t [SRVC_BTS-1:0]pck_tail = pck[BYTE_PER_PACKET-1 -: SRVC_BTS];

    always_ff @(posedge clk) begin
        ndl_pck_vld <= 0;

        if(ndl_chk_pck) begin
            if( pck_hd == HEADER && pck_tail == TERMINATOR ) begin
                ndl_pck_vld <= 1;
                pck_pload <= pck[SRVC_BTS +: BYTE_PER_PACKET - SRVC_BTS*2]; // нагрузка пакета (без заголовка и терминатора)
            end
        end
    end

endmodule

`endif // _validator_