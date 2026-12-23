module sync_bus (
	//clocks
	// FES: everything runs on the 48 MHz clock. ce_* is high in the clock before
	// the matching upstream clock rises; *_rise marks that a strobe has risen.
	input clkm_48MHZ,
	input ce_6MHZ,
	input ceb_6MHZ,
	input clkm_6MHZ,			//high for the first 48 MHz clock of a pixel
	//input CLK2,
	//input CLK3,
	//input clkm_3MHZ,			//pixel_clk?
	input RESET_n,
	input SPH1_rise,
	input SPH2_rise,
	input SPH3_rise,
	input VINV,
	input HINV,
	input [7:0] Z80A_DATABUS,
	
	output [8:0] SB_HN, 		//128HN=[7],64=[6],32=[5],16=[4],8=[3],4=[2],2=[1],1HN=[0]
	output [7:0] SB_H, 		//128H=[7],64=[6],32=[5],16=[4],8=[3],4=[2],2=[1],1H=[0]
	output reg [4:0] SB_HM, //HBL=[4],128HM=[3],64HM=[2],32HM=[1],16HM=[0]
	output [7:0] SB_V,		//128V=[7],64V=[6],32V=[5],16V=[4],8V=[3],4V=[2],2V=[1],1V=[0]
	output reg [7:0] PH,
	output VSYNC,
	output HSYNC,
	output reg VBL,			//V.BL
	output VBL_rise,			//FES: VBL goes high at the end of this clock
	output HBL,					//H.BL
	output BLANK,
	output SN1LD,
	output SN2LD,
	output SN3LD,
	output PH01_rise,
	output PH45_rise,
	output PH67_rise,
	output HLP0,
	output HLP1,	
	output HLP2
);

reg PH01,PH45,PH67;
reg [8:0] HPIX;
reg [8:0] VPIX;

				 
// FES: the counters below clock each other on the board. Here each takes the
// next value of the one before it, so all of them still change on one edge.
wire [8:0] HPIX_nx = (HPIX==9'd511) ? {9'd128} : HPIX+9'd1; //was d128
wire [7:0] PH_nx = {PH[6:0],!(&HPIX[2:1])};

always @(posedge clkm_48MHZ) if (ce_6MHZ) begin
	HPIX <= HPIX_nx;
	PH <= PH_nx;
end
	

reg nVINC;
wire nVINC_nx = HPIX_nx[8] | ((HPIX_nx[0] & ~HPIX[0]) ? !(&HPIX_nx[6:4]) : nVINC);
wire VINC = ce_6MHZ & nVINC & ~nVINC_nx;
wire [8:0] VPIX_nx = (VPIX==9'd511) ? 9'd248 : VPIX+9'd1;

always @(posedge clkm_48MHZ) begin
	if (ce_6MHZ) nVINC <= nVINC_nx;
	if (VINC) VPIX <= VPIX_nx;
end

assign HSYNC = ((HPIX>=160)&(HPIX<=192)); //192	

wire VPIX4_rise = VINC & VPIX_nx[4] & ~VPIX[4];
assign VBL_rise = VPIX4_rise & (&VPIX_nx[7:5]) & ~VBL;
always @(posedge clkm_48MHZ) if (VPIX4_rise) VBL<=(&VPIX_nx[7:5]); //VN128&VN64&VN32

assign VSYNC = VPIX[8];//VNSYNC;

assign SB_HN = HPIX[8:0];
assign HBL   = !HPIX[8];
assign SB_H  = HINV ? ~HPIX[7:0] : HPIX[7:0];
assign SB_V  = VINV ? ~VPIX[7:0] : VPIX[7:0];
assign BLANK = VBL|HBL;

//724 BUS
reg [2:0] DH1,DH2,DH3;
always @(posedge clkm_48MHZ) begin
	if (SPH1_rise) DH1 <= Z80A_DATABUS[2:0];
	if (SPH2_rise) DH2 <= Z80A_DATABUS[2:0];
	if (SPH3_rise) DH3 <= Z80A_DATABUS[2:0];
end

assign SN1LD =(DH1!=HPIX[2:0]);
assign SN2LD =(DH2!=HPIX[2:0]);
assign SN3LD =(DH3!=HPIX[2:0]);

// FES: the loads that PH01, PH45 and PH67 clocked, in the clock they rise.
assign PH01_rise = ceb_6MHZ & PH[0] & ~PH01;
assign PH45_rise = ceb_6MHZ & PH[4] & ~PH45;
assign PH67_rise = ceb_6MHZ & PH[6] & ~PH67;

always @(posedge clkm_48MHZ) if (ceb_6MHZ) begin
	PH01  <= (PH[0]);
	PH45  <= (PH[4]);
	PH67  <= (PH[6]);
end

wire syncHM=(|PH[4:3])|!HPIX[3];
wire [3:0] U26_Q;

wire syncHM_nx=(|PH_nx[4:3])|!HPIX_nx[3];
always @(posedge clkm_48MHZ) if (ce_6MHZ & syncHM_nx & ~syncHM) SB_HM<=HPIX_nx[8:4];

wire en    = ~syncHM & ~VBL;
wire [1:0] sel = {~SB_HM[4], SB_HM[3]};
assign U26_Q = ~({4{en}} & (4'b0001 << sel));
// FES: high in the first clock of a pixel; hit_bus takes them as enables.
assign {HLP2, HLP1, HLP0} = {~U26_Q[3], ~U26_Q[1], ~U26_Q[0]} & {3{clkm_6MHZ}};

endmodule
