REPORT zz_2112_search.

TABLES: sflight,
        zz_2112_sview,
        spfli,
        sbook.

DATA: ok_code     TYPE sy-ucomm,
      it_sview    TYPE TABLE OF zz_2112_sview,
      wa_sview    TYPE zz_2112_sview,
      total_seats TYPE i,
      total_av TYPE i,
      total_oc TYPE i,
      utili TYPE p DECIMALS 2. " Changed to packed with decimals for percentage

*---------------------------------------------------------------------*
*   Event Block
*---------------------------------------------------------------------*
START-OF-SELECTION.
  CALL SCREEN 100.

*---------------------------------------------------------------------*
*   Screen 100 PBO
*---------------------------------------------------------------------*
MODULE status_0100 OUTPUT.
  SET TITLEBAR 'T100'.
ENDMODULE.

*---------------------------------------------------------------------*
*   Screen 100 PAI
*---------------------------------------------------------------------*
MODULE user_command_0100 INPUT.
  CASE sy-ucomm.
    WHEN 'BACK' OR 'EXIT' OR '%CANC' OR 'CANCEL'.
      LEAVE PROGRAM.

    WHEN 'CHECKBUTTON'.
      " Execute results display
      LEAVE TO LIST-PROCESSING.
      PERFORM display_results.

    WHEN 'DELETEINPUT'.
      PERFORM clear_input_fields.

  ENDCASE.
ENDMODULE.

*---------------------------------------------------------------------*
*   Form to clear inputs
*---------------------------------------------------------------------*
FORM clear_input_fields.
  CLEAR: sflight,
         zz_2112_sview,
         spfli,
         sbook-class.
  LEAVE TO SCREEN 100.
ENDFORM.

*---------------------------------------------------------------------*
*   Display results as box table
*---------------------------------------------------------------------*
FORM display_results.
  CLEAR: it_sview.
  SELECT * FROM zz_2112_sview
    INTO TABLE it_sview.

  IF it_sview IS INITIAL.
    WRITE: / 'No data found in view.'.
    RETURN.
  ENDIF.

  SORT it_sview BY fldate connid.

  " ------------------------------
  " Count entries and total seats
  " ------------------------------
  DATA(lv_count)       = 0.
  DATA(lv_total_seats) = 0.

  LOOP AT it_sview INTO wa_sview.
    IF ( sflight-fldate IS INITIAL OR wa_sview-fldate >= sflight-fldate )
       AND ( zz_2112_sview-fldate IS INITIAL OR wa_sview-fldate <= zz_2112_sview-fldate )
       AND ( spfli-countryfr IS INITIAL OR wa_sview-countryfr = spfli-countryfr )
       AND ( spfli-cityfrom  IS INITIAL OR wa_sview-cityfrom  = spfli-cityfrom  )
       AND ( spfli-countryto IS INITIAL OR wa_sview-countryto = spfli-countryto )
       AND ( spfli-cityto    IS INITIAL OR wa_sview-cityto    = spfli-cityto ).

      lv_count = lv_count + 1.
      lv_total_seats = lv_total_seats +
                       wa_sview-seatsmax +
                       wa_sview-seatsmax_b +
                       wa_sview-seatsmax_f.
    ENDIF.
  ENDLOOP.

  " ------------------------------
  " Print selected class and totals
  " ------------------------------
  IF lv_count = 0.
    WRITE: / 'No entries matched the given criteria.'.
    RETURN.
  ELSE.
    " Determine class description based on sbook-class value
    DATA: lv_class_desc TYPE string.

    CASE sbook-class.
      WHEN 'C'.
        lv_class_desc = 'Business class'.
      WHEN 'Y'.
        lv_class_desc = 'Economy class'.
      WHEN 'F'.
        lv_class_desc = 'First class'.
      WHEN OTHERS.
        lv_class_desc = 'All classes'.
    ENDCASE.

    " Print the results with class description
    WRITE: / 'Found:', lv_count, 'Flights.', 'You choose', lv_class_desc.
    SKIP 1.
  ENDIF.

  " ------------------------------
  " Print table header (without color formatting)
  " ------------------------------
  ULINE.
  WRITE: / '| Date       ' NO-GAP,
           15 '| From         ' NO-GAP,
           31 '| To           ' NO-GAP,
           44 '| Total S. ' NO-GAP,
           61 '| Available S.' NO-GAP,
           77 '| Utilization ' NO-GAP,
           99 '| Airline       ' NO-GAP,
           115 '|'.
  ULINE.

  " ------------------------------
  " Print rows with color coding
  " ------------------------------
  LOOP AT it_sview INTO wa_sview.
    IF ( sflight-fldate IS INITIAL OR wa_sview-fldate >= sflight-fldate )
       AND ( zz_2112_sview-fldate IS INITIAL OR wa_sview-fldate <= zz_2112_sview-fldate )
       AND ( spfli-countryfr IS INITIAL OR wa_sview-countryfr = spfli-countryfr )
       AND ( spfli-cityfrom  IS INITIAL OR wa_sview-cityfrom  = spfli-cityfrom  )
       AND ( spfli-countryto IS INITIAL OR wa_sview-countryto = spfli-countryto )
       AND ( spfli-cityto    IS INITIAL OR wa_sview-cityto    = spfli-cityto ).

      " Calculate utilization based on selected class
      CASE sbook-class.
        WHEN 'C'.
          total_seats =  wa_sview-seatsmax_b.
          total_av = total_seats -  wa_sview-seatsocc_b.
          total_oc =  wa_sview-seatsocc_b.
          IF total_seats > 0.
            utili = ( total_oc * 100 ) / total_seats.
          ELSE.
            utili = 0.
          ENDIF.
        WHEN 'Y'.
          total_seats =  wa_sview-seatsmax.
          total_av = total_seats -  wa_sview-seatsocc.
          total_oc =  wa_sview-seatsocc.
          IF total_seats > 0.
            utili = ( total_oc * 100 ) / total_seats.
          ELSE.
            utili = 0.
          ENDIF.
        WHEN 'F'.
          total_seats =  wa_sview-seatsmax_f.
          total_av = total_seats -  wa_sview-seatsocc_f.
          total_oc =  wa_sview-seatsocc_f.
          IF total_seats > 0.
            utili = ( total_oc * 100 ) / total_seats.
          ELSE.
            utili = 0.
          ENDIF.
        WHEN OTHERS.
          total_seats = wa_sview-seatsmax + wa_sview-seatsmax_b + wa_sview-seatsmax_f.
          total_av = total_seats - ( wa_sview-seatsocc + wa_sview-seatsocc_b + wa_sview-seatsocc_f ).
          total_oc = wa_sview-seatsocc + wa_sview-seatsocc_b + wa_sview-seatsocc_f.
          IF total_seats > 0.
            utili = ( total_oc * 100 ) / total_seats.
          ELSE.
            utili = 0.
          ENDIF.
      ENDCASE.

      " Apply color based on utilization percentage
      IF utili < 90.
        FORMAT COLOR COL_POSITIVE. " Green
      ELSEIF utili BETWEEN 90 AND 99.
        FORMAT COLOR COL_TOTAL.    " Yellow
      ELSEIF utili = 100.
        FORMAT COLOR COL_NEGATIVE. " Red
      ENDIF.

      WRITE: / '|', wa_sview-fldate     NO-GAP,
               15 '|', wa_sview-cityfrom NO-GAP,
               31 '|', wa_sview-cityto   NO-GAP,
               44 '|', total_seats       NO-GAP,
               61'|', total_av          NO-GAP,
               77'|', utili , '% '     NO-GAP,
               99'|', wa_sview-carrname NO-GAP,
              115 '|'.

      " Reset formatting for the next line
      FORMAT RESET.

      ULINE.
    ENDIF.
  ENDLOOP.

ENDFORM.